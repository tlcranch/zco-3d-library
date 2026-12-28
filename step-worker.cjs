'use strict';
const {parentPort,workerData}=require('node:worker_threads');
const fs=require('node:fs');
(async()=>{
 const stat=fs.statSync(workerData.path);
 if(!stat.isFile()||stat.size>64*1024*1024)throw Error('STEP preview supports files up to 64 MB. Use Open for larger files.');
 const occt=await require('occt-import-js')({print:()=>{},printErr:()=>{}});
 const model=occt.ReadStepFile(fs.readFileSync(workerData.path),{linearUnit:'millimeter',linearDeflectionType:'bounding_box_ratio',linearDeflection:.001,angularDeflection:.5});
 if(!model.success||!model.meshes?.length)throw Error('No displayable solid or surface was found in this STEP file.');
 let triangles=0;
 for(const mesh of model.meshes){const ids=mesh.index?.array,points=mesh.attributes?.position?.array;if(!ids||!points||ids.length%3||points.length%3)throw Error('Invalid STEP mesh.');triangles+=ids.length/3;}
 if(!triangles||triangles>1000000)throw Error('This STEP model is too complex for the built-in preview. Use Open in your CAD app or slicer.');
 const stl=Buffer.alloc(84+triangles*50);stl.writeUInt32LE(triangles,80);let offset=84;
 for(const mesh of model.meshes){const points=mesh.attributes.position.array;for(let i=0;i<mesh.index.array.length;i+=3){for(let j=0;j<3;j++){const index=mesh.index.array[i+j];if(!Number.isInteger(index)||index<0||index*3+2>=points.length)throw Error('Invalid STEP vertex index.');for(let k=0;k<3;k++){const value=points[index*3+k];if(!Number.isFinite(value)||Math.abs(value)>1e30)throw Error('Invalid STEP coordinates.');stl.writeFloatLE(value,offset+12+j*12+k*4);}}offset+=50;}}
 parentPort.postMessage({format:'stl',data:stl.toString('base64'),note:'STEP surface preview, converted to millimeters. Curves are approximated; colors and CAD editing are not included. Original file unchanged.'});
})().catch(e=>parentPort.postMessage({format:'unsupported',warning:true,note:'Cannot preview this STEP file. '+e.message+' Your original file has not been changed.'}));
