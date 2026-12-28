'use strict';
const {app,BrowserWindow,ipcMain,dialog,Menu,shell,clipboard}=require('electron');
const fs=require('node:fs'),path=require('node:path'),http=require('node:http');
const {spawn}=require('node:child_process');
const {previewStep,cancelStep}=require('./step-preview.cjs');
const {pathToFileURL}=require('node:url');
const testRoot=process.argv.find(x=>x.startsWith('--zco-test-data='))?.slice('--zco-test-data='.length);
if(testRoot){if(!path.isAbsolute(testRoot))throw Error('Test data root must be absolute.');app.setPath('userData',path.join(testRoot,'desktop-profile'));}
const dataRoot=testRoot||path.join(process.env.LOCALAPPDATA,'ThreeDFileLibrary','Data');
const appRoot=__dirname,uiFile=path.join(appRoot,'renderer','index.html'),uiURL=pathToFileURL(uiFile).href;
const helperRoot=app.isPackaged?path.join(process.resourcesPath,'helper'):path.join(appRoot,'helper');
const icon=app.isPackaged?path.join(process.resourcesPath,'icon.ico'):path.join(appRoot,'build','icon.ico');
const allowed=new Set(['/health','/locations','/index','/scan-status','/scan','/cancel','/reveal','/open','/apps','/open-app','/thumbnail','/thumbnail/save','/move','/bulk/prepare','/bulk/execute','/folder/create','/folder/open','/settings','/preview','/choose-folder','/copy-path']);
const mutations=new Set(['/bulk/execute','/move','/settings','/folder/create']);
let mainWindow,helper,helperState,quitStarted=false,activeMutations=0,startError='';
function serviceRequest(route,body,timeout=15000){return new Promise((resolve,reject)=>{
 if(!helperState)return reject(Error('The local library service is not ready.'));
 const payload=body===undefined?undefined:Buffer.from(JSON.stringify(body));
 if(payload&&payload.length>1048576)return reject(Error('Request exceeds supported size.'));
 const req=http.request({hostname:'127.0.0.1',port:helperState.port,path:route,method:body===undefined?'GET':'POST',headers:{'X-Library-Token':helperState.token,...(payload?{'Content-Type':'application/json','Content-Length':payload.length}:{})}},res=>{
  const chunks=[];let length=0;res.on('data',chunk=>{length+=chunk.length;if(length>400*1024*1024){res.destroy(Error('Preview response exceeds supported size.'));return;}chunks.push(chunk);});res.on('error',reject);res.on('end',()=>{try{const r=JSON.parse(Buffer.concat(chunks).toString('utf8'));if(res.statusCode!==200)reject(Error(r.error||'Library operation failed.'));else resolve(r);}catch(e){reject(e);}});
 });req.setTimeout(Math.min(Math.max(Number(timeout)||15000,1000),600000),()=>req.destroy(Error('Operation timed out. Check the library status before retrying.')));req.on('error',reject);req.end(payload);
});}
async function startHelper(){
 fs.mkdirSync(dataRoot,{recursive:true});
 const stateFile=path.join(dataRoot,'desktop-service.json');
 const exe=path.join(process.env.WINDIR,'System32','WindowsPowerShell','v1.0','powershell.exe');
 const args=['-NoProfile','-STA','-ExecutionPolicy','Bypass','-File',path.join(helperRoot,'Server.ps1'),'-DataRoot',dataRoot,'-ServiceFile','desktop-service.json','-NoClientConfig'];
 if(testRoot)args.push('-NoReveal');
 const log=fs.openSync(path.join(dataRoot,'desktop-helper.log'),'a');
 helper=spawn(exe,args,{windowsHide:true,stdio:['ignore',log,log]});fs.closeSync(log);
 const pid=helper.pid;helper.once('error',e=>startError=e.message);helper.once('exit',code=>{helper=null;if(!quitStarted){startError='Library service stopped (code '+code+').';if(mainWindow&&!mainWindow.isDestroyed())dialog.showMessageBox(mainWindow,{type:'error',title:'Z-Co 3D Library',message:startError,detail:'Close and reopen the app. Your saved library is retained.'});}});
 for(let i=0;i<150;i++){
  if(startError)throw Error(startError);
  try{const state=JSON.parse(fs.readFileSync(stateFile,'utf8'));if(state.pid===pid){helperState=state;const health=await serviceRequest('/health',undefined,1000);if(health.version==='0.6.3')return;}}catch{}
  await new Promise(r=>setTimeout(r,200));
 }
 throw Error('The Windows library helper did not start. See '+path.join(dataRoot,'desktop-helper.log'));
}
async function stopHelper(){
 quitStarted=true;cancelStep();
 if(helper?.pid){const pid=helper.pid;await new Promise(resolve=>{const killer=spawn(path.join(process.env.WINDIR,'System32','taskkill.exe'),['/PID',String(pid),'/T','/F'],{windowsHide:true,stdio:'ignore'});killer.on('error',resolve);killer.on('exit',resolve);});}
 try{const stateFile=path.join(dataRoot,'desktop-service.json'),state=JSON.parse(fs.readFileSync(stateFile,'utf8'));if(state.token===helperState?.token)fs.unlinkSync(stateFile);}catch{}
}
function logError(e){try{fs.mkdirSync(dataRoot,{recursive:true});fs.appendFileSync(path.join(dataRoot,'desktop-error.log'),new Date().toISOString()+' '+e.stack+'\n');}catch{}}
const ownsLock=app.requestSingleInstanceLock();
if(!ownsLock){app.quit();}else{
 app.on('second-instance',()=>{if(mainWindow){if(mainWindow.isMinimized())mainWindow.restore();mainWindow.show();mainWindow.focus();}});
 ipcMain.handle('library:request',async(event,route,body,timeout)=>{
  if(!mainWindow||event.sender!==mainWindow.webContents||event.senderFrame!==mainWindow.webContents.mainFrame||event.senderFrame.url!==uiURL||!allowed.has(route))throw Error('Unsupported library request.');
  if(route==='/index'){
   const result=await serviceRequest(route,body,timeout);
   for(const entry of result.files||[])if(['.step','.stp'].includes(entry.ext.toLowerCase()))entry.preview=true;
   return result;
  }
  if(route==='/preview'){
   const index=await serviceRequest('/index'),entry=index.files.find(f=>f.id===body?.id);
   if(entry&&['.step','.stp'].includes(entry.ext.toLowerCase())){
    const permission=await serviceRequest(route,body,timeout);
    if(permission.requiresDownload||permission.warning)return permission;
    return await previewStep(entry.path);
   }
  }
  if(['/open-app','/open','/reveal'].includes(route)){
   const index=await serviceRequest('/index'),entry=index.files.find(f=>f.id===body?.id);
   if(!entry||!fs.existsSync(entry.path)||!fs.statSync(entry.path).isFile())throw Error('File moved or unavailable. Rescan its folder.');
   if(route==='/reveal'){if(testRoot)return {opened:false};shell.showItemInFolder(entry.path);return {opened:true};}
   if(route==='/open'||body.app==='default'){if(testRoot)return {opened:false};const error=await shell.openPath(entry.path);if(error)throw Error(error);return {opened:true};}
   const apps=await serviceRequest('/apps'),target=apps.apps.find(a=>a.id===body.app&&a.formats.includes(entry.ext));
   if(!target)throw Error('This application is unavailable for this file format.');
   if(testRoot)return {opened:false,application:target.name};
   await new Promise((resolve,reject)=>{const child=spawn(target.path,[entry.path],{detached:true,stdio:'ignore'});child.once('error',reject);child.once('spawn',()=>{child.unref();resolve();});});
   return {opened:true,application:target.name};
  }
  if(route==='/folder/open'){if(!path.isAbsolute(body?.path||'')||!fs.existsSync(body.path)||!fs.statSync(body.path).isDirectory())throw Error('Folder unavailable.');if(testRoot)return {opened:false};const error=await shell.openPath(body.path);if(error)throw Error(error);return {opened:true};}
  if(route==='/copy-path'){const index=await serviceRequest('/index');const entry=index.files.find(f=>f.id===body?.id);if(!entry)throw Error('Select an indexed file.');clipboard.writeText(entry.path);return {copied:true};}
  if(route==='/choose-folder'){const r=await dialog.showOpenDialog(mainWindow,{title:body?.purpose==='move'?'Choose destination folder':'Choose a folder to scan',properties:['openDirectory','createDirectory']});return {path:r.canceled?'':r.filePaths[0]};}
  const mutates=mutations.has(route)&&body!==undefined;if(mutates)activeMutations++;
  try{return await serviceRequest(route,body,timeout);}finally{if(mutates)activeMutations--;}
 });
 app.whenReady().then(async()=>{
  app.setAppUserModelId('com.zcohtk.library3d');
  mainWindow=new BrowserWindow({title:'Z-Co 3D Library',width:1440,height:1000,minWidth:760,minHeight:600,show:false,backgroundColor:'#0f1f33',icon,webPreferences:{preload:path.join(appRoot,'preload.cjs'),nodeIntegration:false,contextIsolation:true,sandbox:true,webSecurity:true,devTools:!app.isPackaged||!!testRoot}});
  mainWindow.webContents.setWindowOpenHandler(()=>({action:'deny'}));
  mainWindow.webContents.on('will-navigate',(e,url)=>{if(url!==uiURL)e.preventDefault();});
  mainWindow.webContents.session.setPermissionRequestHandler((_wc,_permission,callback)=>callback(false));
  Menu.setApplicationMenu(Menu.buildFromTemplate([{label:'File',submenu:[{label:'Open library data folder',click:()=>shell.openPath(dataRoot)},{type:'separator'},{role:'quit'}]},{label:'Edit',submenu:[{role:'undo'},{role:'redo'},{type:'separator'},{role:'cut'},{role:'copy'},{role:'paste'},{role:'selectAll'}]},{label:'View',submenu:[{role:'resetZoom'},{role:'zoomIn'},{role:'zoomOut'},{role:'togglefullscreen'}]},{label:'Help',submenu:[{label:'About Z-Co 3D Library',click:()=>dialog.showMessageBox(mainWindow,{title:'Z-Co 3D Library',message:'Z-Co 3D Library '+app.getVersion(),detail:'Local 3D model organizer by Z-Co.\nYour library data is retained when the app is uninstalled.\nWindows x64 desktop preview release.'})}]}]));
  mainWindow.on('close',e=>{if(activeMutations){e.preventDefault();dialog.showMessageBoxSync(mainWindow,{type:'info',title:'Operation in progress',message:'Please wait for file operations and library saves to finish before closing.'});}});
  await mainWindow.loadFile(path.join(appRoot,'renderer','starting.html'));mainWindow.show();await startHelper();await mainWindow.loadFile(uiFile);
 }).catch(async e=>{logError(e);dialog.showErrorBox('Z-Co 3D Library could not start',e.message);await stopHelper();app.exit(1);});
 app.on('before-quit',e=>{if(quitStarted)return;e.preventDefault();if(activeMutations){dialog.showMessageBoxSync(mainWindow,{type:'info',message:'Wait for the current file operation or save to finish.'});return;}stopHelper().finally(()=>app.exit(0));});
 app.on('window-all-closed',()=>app.quit());
}
