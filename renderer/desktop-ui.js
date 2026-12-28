'use strict';
window.zcoPrompt=message=>new Promise(resolve=>{
 const dialog=document.createElement('dialog'),form=document.createElement('form');form.method='dialog';
 const title=document.createElement('h2');title.textContent=message;
 const input=document.createElement('input');input.setAttribute('aria-label',message);input.maxLength=80;input.required=true;
 const buttons=document.createElement('div');buttons.className='actions';
 const cancel=document.createElement('button');cancel.type='button';cancel.textContent='Cancel';cancel.onclick=()=>dialog.close();
 const save=document.createElement('button');save.type='submit';save.textContent='Create collection';save.className='primary';
 let value=null;form.onsubmit=e=>{e.preventDefault();value=input.value.trim()||null;dialog.close();};
 buttons.append(cancel,save);form.append(title,input,buttons);dialog.append(form);document.body.append(dialog);
 dialog.addEventListener('close',()=>{resolve(value);dialog.remove();},{once:true});dialog.showModal();input.focus();
});
