Add-Type -AssemblyName System.Security
function Cloud-File($File){$a=[int]$File.Attributes;return (($a -band 0x1000) -ne 0 -or ($a -band 0x400000) -ne 0 -or ($a -band 0x40000) -ne 0)}
function Thumbnail-Key($File){$sha=[Security.Cryptography.SHA256]::Create();try{([BitConverter]::ToString($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes('solid-v1|'+$File.FullName.ToLowerInvariant()+'|'+$File.Length+'|'+$File.LastWriteTimeUtc.Ticks)))).Replace('-','').ToLowerInvariant()}finally{$sha.Dispose()}}
function Thumbnail-Path([string]$Key){if($Key -notmatch '^[a-f0-9]{64}$'){throw 'Invalid thumbnail key.'};Join-Path (Join-Path $DataRoot 'Thumbnails') ($Key+'.png')}
function Test-Png([byte[]]$Bytes,[int]$Limit=2048){if($Bytes.Length -lt 24 -or [BitConverter]::ToString($Bytes[0..7]) -ne '89-50-4E-47-0D-0A-1A-0A'){throw 'Thumbnail must be PNG.'};$w=[double]$Bytes[16]*16777216+[double]$Bytes[17]*65536+[double]$Bytes[18]*256+$Bytes[19];$h=[double]$Bytes[20]*16777216+[double]$Bytes[21]*65536+[double]$Bytes[22]*256+$Bytes[23];if($w -lt 1 -or $h -lt 1 -or $w -gt $Limit -or $h -gt $Limit){throw 'Thumbnail dimensions exceed limit.'}}
function Get-Thumbnail($Id){
 $entry=Indexed-File $Id;$file=Get-Item -LiteralPath $entry.path
 if(Cloud-File $file){return @{cloud=$true}}
 if(!$entry.preview -and $entry.ext -notin @('.step','.stp')){return @{unsupported=$true}}
 $key=Thumbnail-Key $file;$path=Thumbnail-Path $key
 if(Test-Path -LiteralPath $path){return @{image=('data:image/png;base64,'+[Convert]::ToBase64String([IO.File]::ReadAllBytes($path)));key=$key}}
 if($entry.ext -eq '.3mf'){
  try{$stream=[IO.File]::OpenRead($entry.path);try{$zip=New-Object IO.Compression.ZipArchive $stream,([IO.Compression.ZipArchiveMode]::Read);try{$thumb=$zip.Entries|Where-Object {$_.FullName -match '(?i)(^|/)(thumbnail|plate_1|plate_1_small)\.png$' -and $_.Length -le 2MB}|Select-Object -First 1;if($thumb){$input=$thumb.Open();$memory=New-Object IO.MemoryStream;try{$buffer=New-Object byte[] 8192;while(($n=$input.Read($buffer,0,$buffer.Length)) -gt 0){if($memory.Length+$n -gt 2MB){throw 'Thumbnail too large'};$memory.Write($buffer,0,$n)};$bytes=$memory.ToArray();Test-Png $bytes;return @{image=('data:image/png;base64,'+[Convert]::ToBase64String($bytes));key=$key}}finally{$input.Dispose();$memory.Dispose()}}}finally{$zip.Dispose()}}finally{$stream.Dispose()}}catch{}
 }
 if($entry.ext -ne '.3mf' -and $file.Length -gt 20MB){return @{manual=$true;key=$key;message='Open this larger file once to create its thumbnail.'}}
 return @{render=$true;key=$key}
}
function Save-Thumbnail($Body){
 $entry=Indexed-File $Body.id;$file=Get-Item -LiteralPath $entry.path;$key=Thumbnail-Key $file
 if($key -ne $Body.key){throw 'File changed while thumbnail was generated.'}
 if(([string]$Body.image).Length -gt 350000){throw 'Thumbnail too large.'}
 $bytes=[Convert]::FromBase64String([string]$Body.image);if($bytes.Length -gt 256KB){throw 'Thumbnail too large.'};Test-Png $bytes 512
 $folder=Join-Path $DataRoot 'Thumbnails';[void][IO.Directory]::CreateDirectory($folder);$path=Thumbnail-Path $key
 if(!(Test-Path -LiteralPath $path) -and @(Get-ChildItem -LiteralPath $folder -Filter *.png -File).Count -ge 5000){return @{saved=$false}}
 $temp=Join-Path $folder ([Guid]::NewGuid().ToString('N')+'.tmp');try{[IO.File]::WriteAllBytes($temp,$bytes);Move-Item -LiteralPath $temp -Destination $path -Force}finally{if(Test-Path -LiteralPath $temp){Remove-Item -LiteralPath $temp}};return @{saved=$true}
}
function Move-LibraryFile($Body){
 $progress=Join-Path $DataRoot 'scan-status.json';if(($scan -and !$scan.HasExited) -or ((Test-Path -LiteralPath $progress) -and (Get-Content -LiteralPath $progress -Raw|ConvertFrom-Json).state -eq 'running')){throw 'Wait for the scan to finish or cancel it before moving files.'}
 $entry=Indexed-File $Body.id;$source=[IO.Path]::GetFullPath($entry.path);$file=Get-Item -LiteralPath $source
 if(Cloud-File $file){throw 'Download this online-only file in Explorer before moving it, then rescan. This tool will not hydrate it automatically.'}
 if(![IO.Path]::IsPathRooted([string]$Body.destination)){throw 'Choose a full destination folder path.'}
 $folder=[IO.Path]::GetFullPath([string]$Body.destination);if(!(Test-Path -LiteralPath $folder -PathType Container)){throw 'Destination folder does not exist.'}
 $target=[IO.Path]::GetFullPath((Join-Path $folder $file.Name));if(!$target.StartsWith($folder.TrimEnd('\')+'\',[StringComparison]::OrdinalIgnoreCase)){throw 'Invalid destination path.'}
 if([string]::Equals($source,$target,[StringComparison]::OrdinalIgnoreCase)){throw 'The file is already in that folder.'}
 if(Test-Path -LiteralPath $target){throw 'A file with this name already exists in the destination. Nothing was moved.'}
 $updated=($index|ConvertTo-Json -Depth 12 -Compress)|ConvertFrom-Json;$item=@($updated.files|Where-Object {$_.id -eq $entry.id})[0];$item.path=$target;$item.folder=$folder;$item.size=$file.Length;$item.modified=$file.LastWriteTimeUtc.ToString('o');$item.onlineOnly=$false
 $covered=$false;foreach($root in @($updated.roots)){if($target.StartsWith($root.TrimEnd('\')+'\',[StringComparison]::OrdinalIgnoreCase)){$covered=$true;break}};$added=$false;if(!$covered -and @($updated.roots).Count -lt 32){$updated.roots=@($updated.roots)+@($folder);$added=$true}
 $temp=Join-Path $DataRoot ('index-move-'+[Guid]::NewGuid().ToString('N')+'.tmp');[IO.File]::WriteAllText($temp,($updated|ConvertTo-Json -Depth 12 -Compress),(New-Object Text.UTF8Encoding $false))
 try{
  [IO.File]::Move($source,$target)
  if(Test-Path -LiteralPath $source){throw ('Windows left the original in place. A destination copy may exist at '+$target+'. No library location was changed.')}
  try{Move-Item -LiteralPath $temp -Destination (Join-Path $DataRoot 'library-index.json') -Force}catch{
   $originalError=$_.Exception.Message
   try{[IO.File]::Move($target,$source)}catch{[IO.File]::AppendAllText((Join-Path $DataRoot 'move-recovery.txt'),($source+' -> '+$target+"`r`n"));throw ('File moved to '+$target+', but the library could not update. Location recorded in Data\move-recovery.txt. Rescan the destination folder.')}
   throw ('Library update failed; file restored to its original location. '+$originalError)
  }
  $script:indexStamp='';Load-Index
  return @{moved=$true;file=$item;addedRoot=$added;outsideRoots=(!$covered -and !$added);destination=$target}
 }finally{if(Test-Path -LiteralPath $temp){Remove-Item -LiteralPath $temp}}
}
