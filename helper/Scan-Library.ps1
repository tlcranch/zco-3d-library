param([Parameter(Mandatory=$true)][string]$RequestPath)
$ErrorActionPreference='Stop'
Add-Type -Path (Join-Path $PSScriptRoot 'FileMetadata.cs')
$request=Get-Content -LiteralPath $RequestPath -Raw|ConvertFrom-Json
$dataRoot=[IO.Path]::GetDirectoryName($RequestPath)
$progressPath=Join-Path $dataRoot 'scan-status.json'
$cancelPath=Join-Path $dataRoot 'cancel.flag'
$found=New-Object 'Collections.Generic.List[object]'
$seen=New-Object 'Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
$visited=New-Object 'Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
$stack=New-Object 'Collections.Generic.Stack[string]'
$extensions=@('.stl','.3mf','.obj','.amf','.step','.stp','.iges','.igs','.gcode','.gco','.g','.gx','.scad','.blend','.ply','.off','.fpp','.factory','.thing','.ctb','.cbddlp','.photon','.pwma','.pwmx','.sl1','.sl1s')
$excluded=@('$Recycle.Bin','System Volume Information','Windows','Program Files','Program Files (x86)','ProgramData','AppData','.git','node_modules')
$started=[DateTime]::UtcNow;$currentFolder='';$folders=0;$examined=0;$errors=0;$last=Get-Date;$roots=@();$warnings=New-Object 'Collections.Generic.List[string]'
function Write-Atomic([string]$Path,$Value){$temp=$Path+'.tmp';[IO.File]::WriteAllText($temp,(ConvertTo-Json -InputObject $Value -Depth 8 -Compress),(New-Object Text.UTF8Encoding $false));Move-Item -LiteralPath $temp -Destination $Path -Force}
function Progress([string]$State,[string]$Message){Write-Atomic $progressPath @{state=$State;message=$Message;found=$found.Count;folders=$folders;examined=$examined;skipped=$errors;startedAt=$started.ToString('o');elapsedSeconds=[int]([DateTime]::UtcNow-$started).TotalSeconds;pendingFolders=$stack.Count;currentFolder=$currentFolder;updated=[DateTime]::UtcNow.ToString('o')}}
try {
 foreach($path in @($request.roots)){if([string]::IsNullOrWhiteSpace($path)){continue};$full=[IO.Path]::GetFullPath([string]$path);if(!(Test-Path -LiteralPath $full -PathType Container)){throw ('Folder unavailable: '+$full)};$roots+=,$full;$stack.Push($full)}
 if(!$roots.Count){throw 'Choose at least one folder.'}
 Progress 'running' 'Reading folder names and file metadata…'
 $cancelled=$false;$limited=$false
 while($stack.Count){
  if(Test-Path -LiteralPath $cancelPath){$cancelled=$true;break}
  $folder=$stack.Pop();if(!$visited.Add($folder)){continue};$folders++;$currentFolder=$folder
  try{$items=@(Get-ChildItem -LiteralPath $folder -Force -ErrorAction Stop)}catch{$errors++;continue}
  foreach($item in $items){
   if(((Get-Date)-$last).TotalSeconds -ge 1){Progress 'running' ('Scanning '+$folder);$last=Get-Date}
   if(Test-Path -LiteralPath $cancelPath){$cancelled=$true;break}
   if($item.PSIsContainer){if((($item.Attributes -band [IO.FileAttributes]::ReparsePoint) -and ![LibraryFileMetadata]::IsCloudFolder($item.FullName)) -or $item.Name -in $excluded){continue};$stack.Push($item.FullName);continue}
   $examined++;$ext=$item.Extension.ToLowerInvariant();if($ext -notin $extensions){continue};if(!$seen.Add($item.FullName)){continue}
   $attrs=[int]$item.Attributes;$cloud=($attrs -band 0x1000) -ne 0 -or ($attrs -band 0x400000) -ne 0 -or ($attrs -band 0x40000) -ne 0
   $found.Add(@{id=[Guid]::NewGuid().ToString('N');name=$item.Name;path=$item.FullName;folder=$item.DirectoryName;ext=$ext;size=$item.Length;modified=$item.LastWriteTimeUtc.ToString('o');onlineOnly=$cloud;preview=($ext -in @('.stl','.3mf','.obj','.step','.stp'))})
   if($found.Count -ge 100000){$limited=$true;break}
  }
  if($cancelled -or $limited){break}
  if(((Get-Date)-$last).TotalSeconds -ge 1){Progress 'running' ('Scanning '+$folder);$last=Get-Date}
 }
 if($cancelled){Progress 'cancelled' 'Scan cancelled. Your previous library is unchanged.';exit 0}
 if($limited){$warnings.Add('Stopped at the prototype limit of 100,000 matching files. Choose smaller folders for a complete scan.')}
 if($errors){$warnings.Add([string]$errors+' folders could not be read.')}
 $index=@{version=1;scanned=[DateTime]::UtcNow.ToString('o');roots=$roots;files=@($found.ToArray());warnings=@($warnings.ToArray());folders=$folders;examined=$examined}
 Write-Atomic (Join-Path $dataRoot 'library-index.json') $index
 Progress 'complete' ('Scan complete. '+$found.Count+' matching files.'+$(if($limited){' File limit reached.'}else{''}))
}catch{Progress 'failed' ($_.Exception.Message+' Previous library retained.');exit 1}
