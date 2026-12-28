function Find-SlicerApps {
 $entries=New-Object 'Collections.Generic.List[object]';$paths=New-Object 'Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
 $registry=@('HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*','HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*','HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*')
 $records=@(Get-ItemProperty $registry -ErrorAction SilentlyContinue|Where-Object {$_.DisplayName -match 'Creality Print|OrcaSlicer|Orca-Flashforge|Flash Studio|Flashforge Studio|FlashPrint'})
 $exePattern='^(CrealityPrint|Creative3D|Creality Print|orca-slicer|OrcaSlicer|Orca-Flashforge|FlashStudio|FlashStudioDesktop|Flash Studio|FlashforgeStudio|FlashPrint|flash-studio|flashforge-studio)\.exe$'
 $candidates=New-Object 'Collections.Generic.List[object]'
 foreach($r in $records){
  if($r.DisplayIcon -match '^"?(.+?\.exe)"?(?:,\s*-?\d+)?$'){$candidates.Add(@{path=$Matches[1];name=$r.DisplayName;version=$r.DisplayVersion})}
  if($r.InstallLocation -and (Test-Path -LiteralPath $r.InstallLocation -PathType Container)){foreach($exe in @(Get-ChildItem -LiteralPath $r.InstallLocation -File -Filter *.exe -ErrorAction SilentlyContinue)){$candidates.Add(@{path=$exe.FullName;name=$r.DisplayName;version=$r.DisplayVersion})}}
 }
 foreach($base in @($env:ProgramFiles,${env:ProgramFiles(x86)},(Join-Path $env:LOCALAPPDATA 'Programs'))){if(!$base -or !(Test-Path -LiteralPath $base)){continue};foreach($folder in @(Get-ChildItem -LiteralPath $base -Directory -ErrorAction SilentlyContinue|Where-Object {$_.Name -match '^(Creality|Orca|Flash)'})){$folders=@($folder)+@(Get-ChildItem -LiteralPath $folder.FullName -Directory -ErrorAction SilentlyContinue|Select-Object -First 30);foreach($location in $folders){foreach($exe in @(Get-ChildItem -LiteralPath $location.FullName -File -Filter *.exe -ErrorAction SilentlyContinue)){$candidates.Add(@{path=$exe.FullName;name=$folder.Name;version=''})}}}}
 foreach($c in $candidates){if(!(Test-Path -LiteralPath $c.path -PathType Leaf) -or [IO.Path]::GetFileName($c.path) -notmatch $exePattern -or !$paths.Add($c.path)){continue};$name=[string]$c.name;$formats=@('.stl','.obj','.3mf');if([IO.Path]::GetFileName($c.path) -eq 'FlashPrint.exe'){$formats=@('.stl','.obj')};$sha=[Security.Cryptography.SHA256]::Create();try{$id=([BitConverter]::ToString($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($c.path.ToLowerInvariant())))).Replace('-','').ToLowerInvariant()}finally{$sha.Dispose()};$entries.Add(@{id=$id;name=$name;version=[string]$c.version;path=$c.path;formats=$formats})}
 return @($entries.ToArray())
}

