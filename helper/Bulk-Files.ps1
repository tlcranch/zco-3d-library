Add-Type -AssemblyName Microsoft.VisualBasic
$script:bulkPlans=@{}
function Assert-NotScanning {
 $progress=Join-Path $DataRoot 'scan-status.json'
 if(($scan -and !$scan.HasExited) -or ((Test-Path -LiteralPath $progress) -and (Get-Content -LiteralPath $progress -Raw|ConvertFrom-Json).state -eq 'running')){throw 'Finish or cancel the current scan before changing files.'}
}
function New-LibraryFolder($Body){
 $parent=[string]$Body.parent;$name=[string]$Body.name
 if(![IO.Path]::IsPathRooted($parent) -or !(Test-Path -LiteralPath $parent -PathType Container)){throw 'Choose an existing parent folder.'}
 if(!$name.Trim() -or $name -ne $name.Trim() -or $name -in @('.','..') -or $name.EndsWith('.') -or $name.IndexOfAny([IO.Path]::GetInvalidFileNameChars()) -ge 0 -or $name -match '^(CON|PRN|AUX|NUL|COM[1-9]|LPT[1-9])(?:\.|$)'){throw 'Enter a valid new folder name, without slashes.'}
 $path=[IO.Path]::GetFullPath((Join-Path $parent $name));if(Test-Path -LiteralPath $path){throw 'A folder or file with that name already exists.'}
 [void][IO.Directory]::CreateDirectory($path);return @{path=$path}
}
function Prepare-Bulk($Body){
 Assert-NotScanning
 if($Body.operation -notin @('move','copy','delete')){throw 'Choose Move, Copy or Delete.'}
 $ids=@($Body.ids|Select-Object -Unique);if(!$ids.Count -or $ids.Count -gt 10000){throw 'Select between 1 and 10,000 files.'}
 $destination='';if($Body.operation -ne 'delete'){if(![IO.Path]::IsPathRooted([string]$Body.destination)){throw 'Choose a full destination folder path.'};$destination=[IO.Path]::GetFullPath([string]$Body.destination);if(!(Test-Path -LiteralPath $destination -PathType Container)){throw 'Destination folder does not exist.'}}
 $targets=New-Object 'Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase);$items=@()
 foreach($id in $ids){$entry=Indexed-File $id;$file=Get-Item -LiteralPath $entry.path;if(Cloud-File $file){throw ('Download this online-only file in Explorer first: '+$file.Name)};$target=''
  if($Body.operation -ne 'delete'){$target=[IO.Path]::GetFullPath((Join-Path $destination $file.Name));if([string]::Equals($file.FullName,$target,[StringComparison]::OrdinalIgnoreCase)){throw ('File is already in that folder: '+$file.Name)};if((Test-Path -LiteralPath $target) -or !$targets.Add($target)){throw ('Destination name conflict: '+$file.Name+'. Nothing changed. Choose another folder or reduce your selection.')}}
  $items+=@{id=[string]$id;path=$file.FullName;name=$file.Name;size=$file.Length;ticks=$file.LastWriteTimeUtc.Ticks;target=$target}
 }
 $script:bulkPlans.Clear();$token=[Guid]::NewGuid().ToString('N');$script:bulkPlans[$token]=@{operation=[string]$Body.operation;destination=$destination;items=$items;created=Get-Date}
 return @{token=$token;operation=$Body.operation;destination=$destination;items=$items;count=$items.Count}
}
function Save-BulkIndex($Updated){
 $temp=Join-Path $DataRoot ('bulk-index-'+[Guid]::NewGuid().ToString('N')+'.tmp')
 try{[IO.File]::WriteAllText($temp,($Updated|ConvertTo-Json -Depth 12 -Compress),(New-Object Text.UTF8Encoding $false));Move-Item -LiteralPath $temp -Destination (Join-Path $DataRoot 'library-index.json') -Force;$script:indexStamp='';Load-Index}finally{if(Test-Path -LiteralPath $temp){Remove-Item -LiteralPath $temp}}
}
function Execute-Bulk($Body){
 Assert-NotScanning
 $plan=$script:bulkPlans[[string]$Body.token];if(!$plan -or $Body.confirmed -ne $true -or ((Get-Date)-$plan.created).TotalMinutes -gt 15){throw 'Confirmation expired or missing. Review the selection again.'}
 $script:bulkPlans.Remove([string]$Body.token)
 # Recheck the whole plan before making the first change.
 foreach($item in $plan.items){$entry=Indexed-File $item.id;$f=Get-Item -LiteralPath $entry.path;if($f.FullName -ne $item.path -or $f.Length -ne $item.size -or $f.LastWriteTimeUtc.Ticks -ne $item.ticks -or (Cloud-File $f)){throw 'A selected file changed. Nothing changed; review the selection again.'};if($item.target -and (Test-Path -LiteralPath $item.target)){throw 'A destination file appeared. Nothing changed; review the selection again.'}}
 $results=@();$failure='';$failedId=''
 foreach($item in $plan.items){try{
  if($plan.operation -eq 'move'){$r=Move-LibraryFile @{id=$item.id;destination=$plan.destination};$results+=@{id=$item.id;oldPath=$item.path;path=$r.destination;operation='move'}}
  else{
   Load-Index;$updated=($index|ConvertTo-Json -Depth 12 -Compress)|ConvertFrom-Json
   if($plan.operation -eq 'copy'){
    [IO.File]::Copy($item.path,$item.target,$false)
    $new=(@($updated.files|Where-Object {$_.id -eq $item.id})[0]|ConvertTo-Json -Depth 12)|ConvertFrom-Json;$new.id=[Guid]::NewGuid().ToString();$new.path=$item.target;$new.folder=$plan.destination;$meta=Get-Item -LiteralPath $item.target;$new.modified=$meta.LastWriteTimeUtc.ToString('o');$new.onlineOnly=$false;$updated.files=@($updated.files)+@($new)
    $covered=$false;foreach($root in @($updated.roots)){if($item.target.StartsWith($root.TrimEnd('\')+'\',[StringComparison]::OrdinalIgnoreCase)){$covered=$true;break}};if(!$covered -and @($updated.roots).Count -lt 32){$updated.roots=@($updated.roots)+@($plan.destination)}
   }else{
    # Windows recycle-bin API; never silently fall back to permanent deletion.
    [Microsoft.VisualBasic.FileIO.FileSystem]::DeleteFile($item.path,[Microsoft.VisualBasic.FileIO.UIOption]::OnlyErrorDialogs,[Microsoft.VisualBasic.FileIO.RecycleOption]::SendToRecycleBin,[Microsoft.VisualBasic.FileIO.UICancelOption]::ThrowException)
    $updated.files=@($updated.files|Where-Object {$_.id -ne $item.id})
   }
   $results+=@{id=$item.id;oldPath=$item.path;path=$item.target;operation=$plan.operation};Save-BulkIndex $updated
  }
 }catch{$failure=$_.Exception.Message;$failedId=$item.id;break}}
 $completedIds=@($results|ForEach-Object {$_.id});$report=@();foreach($item in $plan.items){$state=if($item.id -in $completedIds){'completed'}elseif($item.id -eq $failedId){'failed'}else{'not attempted'};$report+=@{path=$item.path;target=$item.target;status=$state;error=$(if($item.id -eq $failedId){$failure}else{''})}}
 return @{report=$report;completed=@($results);requested=$plan.items.Count;error=$failure;message=$(if($failure){'Stopped after an error. Completed changes remain applied. Rescan if library locations look stale.'}else{'Completed.'})}
}
