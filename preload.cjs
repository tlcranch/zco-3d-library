'use strict';
const {contextBridge,ipcRenderer}=require('electron');
contextBridge.exposeInMainWorld('zcoDesktop',{
 request:(route,body,timeout)=>ipcRenderer.invoke('library:request',route,body,timeout)
});
