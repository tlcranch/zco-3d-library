'use strict';
const {Worker}=require('node:worker_threads');
const path=require('node:path');
let active=null;
let pending=Promise.resolve();
const warning=note=>({format:'unsupported',warning:true,note:note+' Your original file has not been changed.'});
function convertStep(file){
 return new Promise(resolve=>{
  const worker=new Worker(path.join(__dirname,'step-worker.cjs'),{workerData:{path:file},resourceLimits:{maxOldGenerationSizeMb:512}});
  let done=false,timer;
  const finish=result=>{if(done)return;done=true;clearTimeout(timer);if(active?.worker===worker)active=null;worker.terminate();resolve(result);};
  active={worker,cancel:()=>finish(warning('STEP preview canceled.'))};
  timer=setTimeout(()=>finish(warning('STEP preview took too long. Try opening this model in your CAD app or slicer.')),60000);
  worker.once('message',finish);
  worker.once('error',()=>finish(warning('STEP preview could not be completed. The file may be damaged or too complex.')));
  worker.once('exit',()=>finish(warning('STEP preview stopped before completion.')));
 });
}
function previewStep(file){const next=pending.then(()=>convertStep(file));pending=next.catch(()=>{});return next;}
module.exports={previewStep,cancelStep:()=>active?.cancel()};
