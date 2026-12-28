param([string]$DataRoot='', [switch]$NoReveal, [string]$ServiceFile='service.json', [switch]$NoClientConfig)
$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem
Add-Type -Path (Join-Path $PSScriptRoot 'ModelReader.cs') -ReferencedAssemblies @('System.IO.Compression','System.IO.Compression.FileSystem','System.Xml.Linq','System.Xml','System.Core')
if(!$DataRoot){$DataRoot=Join-Path $PSScriptRoot 'Data'}
[void][IO.Directory]::CreateDirectory($DataRoot)
Add-Type -Path (Join-Path $PSScriptRoot 'LargeStlReader.cs')
$listener=New-Object Net.Sockets.TcpListener ([Net.IPAddress]::Loopback),0;$listener.Start();$port=$listener.LocalEndpoint.Port
$token=[Guid]::NewGuid().ToString('N')+[Guid]::NewGuid().ToString('N')
[IO.File]::WriteAllText((Join-Path $DataRoot $ServiceFile),(@{port=$port;token=$token;pid=$PID;version='0.6.3'}|ConvertTo-Json -Compress))
if(!$NoClientConfig){[IO.File]::WriteAllText((Join-Path $PSScriptRoot 'helper-config.js'),('window.LIBRARY_HELPER='+(@{port=$port;token=$token}|ConvertTo-Json -Compress)+';'))}
$scan=$null;$index=@{files=@();roots=@();warnings=@()};$known=@{};$indexStamp=''
function Load-Index {
 $path=Join-Path $DataRoot 'library-index.json'
 if(Test-Path -LiteralPath $path){$stamp=(Get-Item -LiteralPath $path).LastWriteTimeUtc.Ticks;if($stamp -ne $script:indexStamp){$script:index=Get-Content -LiteralPath $path -Raw -Encoding UTF8|ConvertFrom-Json;$script:known=@{};foreach($entry in $script:index.files){$script:known[$entry.id]=$entry};$script:indexStamp=$stamp}}
}
function Indexed-File($Id){Load-Index;if(!$known.ContainsKey([string]$Id)){throw 'File is not in the saved library. Scan its folder first.'};$entry=$known[[string]$Id];if(!(Test-Path -LiteralPath $entry.path -PathType Leaf)){throw 'File moved or unavailable. Rescan its folder.'};return $entry}
function Reveal($Path,[bool]$Open){if($NoReveal){return $false};$info=New-Object Diagnostics.ProcessStartInfo;$info.UseShellExecute=$true;if($Open){$info.FileName=$Path}else{$info.FileName='explorer.exe';$info.Arguments='/select,"'+$Path+'"'};[void][Diagnostics.Process]::Start($info);return $true}
. (Join-Path $PSScriptRoot 'Library-Extras.ps1')
. (Join-Path $PSScriptRoot 'Installed-Apps.ps1')
. (Join-Path $PSScriptRoot 'Bulk-Files.ps1')
. (Join-Path $PSScriptRoot 'Library-Settings.ps1')
$slicerApps=@()
$lastActivity=Get-Date
try{while($NoClientConfig -or ((Get-Date)-$lastActivity).TotalHours -lt 12){
 if(!$listener.Pending()){Start-Sleep -Milliseconds 100;continue};$client=$listener.AcceptTcpClient();$stream=$null
 try{
  $client.ReceiveTimeout=5000;$client.SendTimeout=30000;$stream=$client.GetStream();$stream.ReadTimeout=5000
  $header=New-Object 'Collections.Generic.List[byte]';while($header.Count -lt 16384){$b=$stream.ReadByte();if($b -lt 0){throw 'Incomplete request'};$header.Add([byte]$b);$n=$header.Count;if($n -ge 4 -and $header[$n-4] -eq 13 -and $header[$n-3] -eq 10 -and $header[$n-2] -eq 13 -and $header[$n-1] -eq 10){break}}
  if($header.Count -ge 16384){throw 'Headers too large'};$lines=[Text.Encoding]::ASCII.GetString($header.ToArray()).Split(@("`r`n"),[StringSplitOptions]::None);$parts=$lines[0].Split(' ');$method=$parts[0];$route=$parts[1];$headers=@{}
  foreach($line in $lines){$colon=$line.IndexOf(':');if($colon -gt 0){$headers[$line.Substring(0,$colon).Trim().ToLowerInvariant()]=$line.Substring($colon+1).Trim()}}
  $status=200;$result=$null
  if($headers.host -ne ('127.0.0.1:'+$port) -or ($headers.ContainsKey('origin') -and $headers.origin -ne 'null')){$status=403;$result=@{error='Origin/host rejected.'}}
  elseif($method -eq 'OPTIONS'){$result=@{ok=$true}}
  elseif($headers['x-library-token'] -ne $token){$status=403;$result=@{error='Invalid local helper token.'}}
  else{
   $lastActivity=Get-Date;$body=$null
   if($method -eq 'POST'){$length=0;if(![int]::TryParse([string]$headers['content-length'],[ref]$length) -or $length -lt 1 -or $length -gt 1048576){throw 'Invalid request size'};$bytes=New-Object byte[] $length;$offset=0;while($offset -lt $length){$read=$stream.Read($bytes,$offset,$length-$offset);if($read -le 0){throw 'Incomplete body'};$offset+=$read};$body=[Text.Encoding]::UTF8.GetString($bytes)|ConvertFrom-Json}
   if($method -eq 'GET' -and $route -eq '/health'){$result=@{ok=$true;version='0.6.3'}}
   elseif($method -eq 'GET' -and $route -eq '/locations'){$locations=@();foreach($item in @(@('Documents',[Environment]::GetFolderPath('MyDocuments')),@('Desktop',[Environment]::GetFolderPath('Desktop')),@('Downloads',(Join-Path $env:USERPROFILE 'Downloads')))){if(Test-Path -LiteralPath $item[1]){$locations+=@{name=$item[0];path=$item[1]}}};$drives=@([IO.DriveInfo]::GetDrives()|Where-Object {$_.IsReady -and $_.DriveType -in @('Fixed','Removable')}|ForEach-Object {@{name=$_.Name;path=$_.RootDirectory.FullName}});$result=@{folders=$locations;drives=$drives}}
   elseif($method -eq 'POST' -and $route -eq '/choose-folder'){Add-Type -AssemblyName System.Windows.Forms;$dialog=New-Object Windows.Forms.FolderBrowserDialog;$dialog.Description=if($body.purpose -eq 'move'){'Choose the destination folder for this file'}else{'Choose a folder to include in the 3D file library'};$dialog.ShowNewFolderButton=($body.purpose -eq 'move');try{$selected=$dialog.ShowDialog();$result=@{path=$(if($selected -eq [Windows.Forms.DialogResult]::OK){$dialog.SelectedPath}else{''})}}finally{$dialog.Dispose()}}
   elseif($method -eq 'POST' -and $route -eq '/bulk/prepare'){$result=Prepare-Bulk $body}
   elseif($method -eq 'POST' -and $route -eq '/bulk/execute'){$result=Execute-Bulk $body}
   elseif($method -eq 'POST' -and $route -eq '/folder/create'){$result=New-LibraryFolder $body}
   elseif($method -eq 'GET' -and $route -eq '/settings'){$result=Read-LibrarySettings}
   elseif($method -eq 'POST' -and $route -eq '/settings'){$result=Write-LibrarySettings $body}
   elseif($method -eq 'POST' -and $route -eq '/folder/open'){if(![IO.Path]::IsPathRooted([string]$body.path) -or !(Test-Path -LiteralPath $body.path -PathType Container)){throw 'Folder unavailable.'};$result=@{opened=(Reveal $body.path $true)}}
   elseif($method -eq 'GET' -and $route -eq '/apps'){$slicerApps=@(Find-SlicerApps);$result=@{apps=$slicerApps}}
   elseif($method -eq 'POST' -and $route -eq '/open-app'){
    $entry=Indexed-File $body.id
    if($body.app -eq 'default'){$result=@{opened=(Reveal $entry.path $true)}}else{
     if(!$slicerApps.Count){$slicerApps=@(Find-SlicerApps)};$app=@($slicerApps|Where-Object {$_.id -eq $body.app})|Select-Object -First 1
     if(!$app -or $entry.ext -notin $app.formats){throw 'This application is not available for this file format.'}
     if($NoReveal){$result=@{opened=$false;application=$app.name}}else{$info=New-Object Diagnostics.ProcessStartInfo;$info.UseShellExecute=$false;$info.FileName=$app.path;$info.Arguments='"'+$entry.path+'"';[void][Diagnostics.Process]::Start($info);$result=@{opened=$true;application=$app.name}}
    }
   }
   elseif($method -eq 'POST' -and $route -eq '/thumbnail'){$result=Get-Thumbnail $body.id}
   elseif($method -eq 'POST' -and $route -eq '/thumbnail/save'){$result=Save-Thumbnail $body}
   elseif($method -eq 'POST' -and $route -eq '/move'){$result=Move-LibraryFile $body}
   elseif($method -eq 'GET' -and $route -eq '/index'){Load-Index;$result=$index}
   elseif($method -eq 'POST' -and $route -eq '/scan'){
    if($scan -and !$scan.HasExited){throw 'A scan is already running.'};$roots=@();foreach($root in @($body.roots)){if(![IO.Path]::IsPathRooted([string]$root)){throw 'Use full folder paths.'};$full=[IO.Path]::GetFullPath([string]$root);if(!(Test-Path -LiteralPath $full -PathType Container)){throw ('Folder not found: '+$full)};$roots+=,$full};if(!$roots.Count -or $roots.Count -gt 32){throw 'Choose between 1 and 32 folders.'}
    $cancel=Join-Path $DataRoot 'cancel.flag';if(Test-Path -LiteralPath $cancel){Remove-Item -LiteralPath $cancel};$progress=Join-Path $DataRoot 'scan-status.json';[IO.File]::WriteAllText($progress,'{"state":"running","message":"Starting scan…","found":0,"folders":0,"examined":0,"skipped":0}');$requestPath=Join-Path $DataRoot 'scan-request.json';[IO.File]::WriteAllText($requestPath,(@{roots=$roots}|ConvertTo-Json -Compress));$exe=Join-Path $env:WINDIR 'System32\WindowsPowerShell\v1.0\powershell.exe';$script=Join-Path $PSScriptRoot 'Scan-Library.ps1';$scan=Start-Process $exe -ArgumentList ('-NoProfile -ExecutionPolicy Bypass -File "'+$script+'" -RequestPath "'+$requestPath+'"') -PassThru -WindowStyle Hidden;$result=@{state='running'}
   }
   elseif($method -eq 'GET' -and $route -eq '/scan-status'){$progress=Join-Path $DataRoot 'scan-status.json';$result=if(Test-Path -LiteralPath $progress){Get-Content -LiteralPath $progress -Raw|ConvertFrom-Json}else{@{state='idle'}};if($scan -and $scan.HasExited -and $result.state -eq 'running'){$result=Get-Content -LiteralPath $progress -Raw|ConvertFrom-Json;if($result.state -eq 'running'){$result=@{state='failed';message='The scan stopped unexpectedly. Your previous library is retained.'}}}}
   elseif($method -eq 'POST' -and $route -eq '/cancel'){[IO.File]::WriteAllText((Join-Path $DataRoot 'cancel.flag'),'cancel');$result=@{ok=$true}}
   elseif($method -eq 'POST' -and $route -in @('/reveal','/open')){$entry=Indexed-File $body.id;$result=@{opened=(Reveal $entry.path ($route -eq '/open'))}}
   elseif($method -eq 'POST' -and $route -eq '/preview'){
    $entry=Indexed-File $body.id;$file=Get-Item -LiteralPath $entry.path;$attrs=[int]$file.Attributes;$cloud=($attrs -band 0x1000) -ne 0 -or ($attrs -band 0x400000) -ne 0 -or ($attrs -band 0x40000) -ne 0
    if($cloud -and !$body.allowDownload){$result=@{requiresDownload=$true;message='This file may need downloading from OneDrive or another cloud provider.'}}
    elseif($entry.ext -eq '.3mf'){try{$mesh=[LibraryModelReader]::Read3mf($entry.path);$result=@{format='stl';data=[Convert]::ToBase64String($mesh);note='3MF build meshes and component transforms; dimensions converted to millimeters. Colors, textures, slicing settings and plate metadata are not shown.'}}catch{
     $cause=$_.Exception;while($cause.InnerException){$cause=$cause.InnerException};$detail=$cause.Message
     if($detail -match 'Cyclic 3MF'){$message='Cannot preview this 3MF: its parts refer back to each other in a loop. The model structure is invalid. Try opening it in your slicer and exporting a fresh 3MF or STL.'}
     elseif($detail -match 'DTD|DOCTYPE|entity'){$message='Preview blocked: this 3MF contains an XML document definition (DTD) that the app does not allow for safety. Keep the protection enabled. If you trust the source, try opening it in your slicer and exporting a fresh 3MF or STL.'}
     elseif($detail -match 'limit|Too many|too deep'){$message='This 3MF is too large or complex for the built-in preview. Use Open to view it in your slicer.'}
     else{$message='Cannot preview this 3MF. Its model data may be damaged or use an unsupported feature. Try Open in your slicer, or export a fresh 3MF or STL.'}
     $result=@{format='unsupported';warning=$true;note=($message+' Your original file has not been changed.')}
    }}

    elseif($entry.ext -in @('.stl','.obj')){if($file.Length -gt 64MB -and $body.allowLarge -ne $true){$result=@{requiresLarge=$true;message='This STL/OBJ exceeds the normal 64 MB preview limit. Loading it may be slow and use substantial memory.'}}elseif($file.Length -gt 256MB){if($entry.ext -ne '.stl'){throw 'Simplified large-file preview currently supports STL. Use Open in your slicer for this OBJ.'};$mesh=[LargeStlReader]::Read($entry.path);$result=@{format='stl';data=[Convert]::ToBase64String($mesh);simplified=$true;note='Simplified voxel preview of the full STL, for identification only. Small features and dimensions are approximate. Original file unchanged.'}}else{$bytes=[IO.File]::ReadAllBytes($entry.path);$result=@{format=$entry.ext.TrimStart('.');data=[Convert]::ToBase64String($bytes);note='STL/OBJ coordinates assumed to be millimeters.'}}}
    elseif($entry.ext -in @('.gcode','.gco','.g','.scad','.step','.stp','.amf','.off','.ply')){$reader=New-Object IO.StreamReader $entry.path;try{$chars=New-Object char[] 12000;$count=$reader.Read($chars,0,$chars.Length);$result=@{format='text';text=$(if($count -gt 0){-join $chars[0..($count-1)]}else{''});note='Text excerpt only; no 3D/toolpath preview for this format yet.'}}finally{$reader.Dispose()}}
    else{$result=@{format='unsupported';note='This format is indexed, but a preview is not available in this prototype.'}}
   }
   else{$status=404;$result=@{error='Unknown endpoint.'}}
  }
 }catch{$status=400;$result=@{error=$_.Exception.Message}}
 try{if($stream){$json=ConvertTo-Json -InputObject $result -Depth 12 -Compress;$payload=[Text.Encoding]::UTF8.GetBytes($json);$response="HTTP/1.1 $status OK`r`nContent-Type: application/json; charset=utf-8`r`nContent-Length: $($payload.Length)`r`nConnection: close`r`nCache-Control: no-store`r`nAccess-Control-Allow-Origin: null`r`nAccess-Control-Allow-Methods: GET, POST, OPTIONS`r`nAccess-Control-Allow-Headers: Content-Type, X-Library-Token`r`nAccess-Control-Allow-Private-Network: true`r`n`r`n";$bytes=[Text.Encoding]::ASCII.GetBytes($response);$stream.Write($bytes,0,$bytes.Length);$stream.Write($payload,0,$payload.Length)}}catch{}finally{$client.Close()}
}}finally{$listener.Stop()}

