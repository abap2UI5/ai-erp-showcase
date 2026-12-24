// Use the same pinned rendering library as the custom controls. Load only
// when the factory is opened, and share it across visits.
let library;
async function three(){
  if(window.z2ui5CciThree)return window.z2ui5CciThree;
  const source=(await abap.Classes.Z2UI5_CL_CCI_LIB_THREE.get()).get();
  const url=URL.createObjectURL(new Blob([source,"\nexport default z2ui5CciThree;"],{type:"text/javascript"}));
  try{return (await import(url)).default;}finally{URL.revokeObjectURL(url);}
}
export function factoryLibrary(){
  return library??=three().catch(error=>{library=null;throw error;});
}
