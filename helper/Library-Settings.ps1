function Validate-LibrarySettings($Value){
 if(!$Value -or $Value.favorites -isnot [array] -or $Value.collections -isnot [array]){throw 'Choose a Z-Co library settings backup.'}
 if(@($Value.favorites).Count -gt 20000 -or @($Value.collections).Count -gt 200){throw 'Settings backup exceeds supported limits.'}
 $favorites=@();foreach($p in @($Value.favorites)){if($p -isnot [string] -or $p.Length -gt 32767){throw 'Invalid favorite path.'};$favorites+=$p.ToLowerInvariant()}
 $collections=@();$ids=New-Object 'Collections.Generic.HashSet[string]'
 foreach($c in @($Value.collections)){if($c.paths -isnot [array] -or !$c.id -or !$ids.Add([string]$c.id) -or ([string]$c.id).Length -gt 100 -or !([string]$c.name).Trim() -or ([string]$c.name).Length -gt 80 -or @($c.paths).Count -gt 20000){throw 'Invalid collection in settings backup.'};$paths=@();foreach($p in @($c.paths)){if($p -isnot [string] -or $p.Length -gt 32767){throw 'Invalid collection path.'};$paths+=$p.ToLowerInvariant()};$collections+=@{id=[string]$c.id;name=[string]$c.name;paths=@($paths|Select-Object -Unique)}}
 return @{favorites=@($favorites|Select-Object -Unique);collections=$collections;view=$(if($Value.view -eq 'list'){'list'}else{'grid'})}
}
function Read-LibrarySettings {
 $path=Join-Path $DataRoot 'library-settings.json'
 if(!(Test-Path -LiteralPath $path)){return @{data=$null}}
 return @{data=(Validate-LibrarySettings (Get-Content -LiteralPath $path -Raw -Encoding UTF8|ConvertFrom-Json))}
}
function Write-LibrarySettings($Body){
 $value=Validate-LibrarySettings $Body.data;$json=$value|ConvertTo-Json -Depth 10 -Compress
 if([Text.Encoding]::UTF8.GetByteCount($json) -gt 900000){throw 'Library settings exceed the supported backup size.'}
 $path=Join-Path $DataRoot 'library-settings.json';$temp=Join-Path $DataRoot ('settings-'+[Guid]::NewGuid().ToString('N')+'.tmp')
 try{[IO.File]::WriteAllText($temp,$json,(New-Object Text.UTF8Encoding $false));if(Test-Path -LiteralPath $path){Copy-Item -LiteralPath $path -Destination ($path+'.bak') -Force};Move-Item -LiteralPath $temp -Destination $path -Force}finally{if(Test-Path -LiteralPath $temp){Remove-Item -LiteralPath $temp}}
 return @{saved=$true;data=$value}
}
