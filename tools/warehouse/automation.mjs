import {buildFactory} from "./factory-scene.mjs";
import {factoryLibrary} from "./three.mjs";

export function monitor(u,read){
  let scene;
  factoryLibrary().then(T=>{
    if(u.signal.aborted)return;
    scene=buildFactory(T,u.$("line"),null,null,u.signal);
    if(read())scene.sync(read());
  }).catch(()=>{u.$("line").hidden=true;});
  return ()=>{if(scene&&read())scene.sync(read());};
}
