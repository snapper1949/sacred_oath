// Rebuild grounded enemy idle loops from the first packed standing key pose.
// Usage: node scripts/refine_enemy_idle.mjs [--preview /absolute/path.gif]
import {execFileSync} from 'node:child_process';
import {mkdtempSync,rmSync,writeFileSync,existsSync} from 'node:fs';
import {dirname,join} from 'node:path';
import {fileURLToPath} from 'node:url';
import {tmpdir} from 'node:os';
const D=process.argv.includes('--hd')?2:1;
const out=join(dirname(fileURLToPath(import.meta.url)),D===2?'../assets/hd/enemies':'../assets/enemies');
const W=96*D,H=80*D;
const mag=(args,opts={})=>execFileSync('magick',args,opts);
const plans={
 swordsman:{sway:[0,1,1,2,2,1,0,-1,-2,-2,-1,0],rise:[1,1,0,0,0,1,2,1,0,0,1,1],phase:0},
 shield:{sway:[0,0,1,1,1,1,1,0,0,-1,-1,-1,-1,-1,0,0],rise:[1,1,1,0,0,0,0,1,1,1,0,0,0,0,1,1],phase:5},
 archer:{sway:[0,0,1,1,1,1,1,0,0,-1,-1,-1,-1,-1,0,0],rise:[0,0,0,1,1,1,2,2,2,1,1,1,0,0,0,0],phase:9}
};
if(existsSync(join(out,'commander_idle.png'))){
 plans.commander={sway:[0,0,1,1,1,1,1,0,0,-1,-1,-1,-1,-1,0,0],rise:[1,1,1,0,0,0,0,1,1,1,0,0,0,0,1,1],phase:3};
}
if(process.argv.includes('--commander-only')){
 for(const k of Object.keys(plans))if(k!=='commander')delete plans[k];
}
const tmp=mkdtempSync(join(tmpdir(),'sacred-oath-enemy-idles-'));
const framesByKind={};
for(const [kind,plan] of Object.entries(plans)){
 const atlas=join(out,kind+'_idle.png'), basePath=join(out,kind+'_idle_base.png');
 if(!existsSync(basePath)||process.argv.includes('--capture-base')){
  mag([atlas,'-crop',W+'x'+H+'+0+0','+repage','PNG32:'+basePath]);
 }
 const base=mag([basePath,'-depth','8','rgba:-'],{maxBuffer:W*H*4+100});
 if(base.length!==W*H*4)throw Error('Invalid cell '+kind);
 const frames=plan.sway.map((weight,i)=>{
  const f=Buffer.alloc(base.length);
  for(let y=0;y<H;y++)for(let x=0;x<W;x++){
   // Taper through hips, knees and ankles; never move heel/toe contact pixels.
   const yy=Math.floor(y/D);
   const support=yy<=50?1:yy<=59?1-(yy-50)*.045:yy<=64?.595-(yy-59)*.075:0;
   const sx=x-Math.sign(weight)*D*Math.round(Math.abs(weight)*support);
   const extension=Math.max(0,Math.min(1,(65-yy)/(kind==='archer'?22:17)));
   const sy=y+D*Math.round(plan.rise[i]*extension);
   if(sx<0||sx>=W||sy<0||sy>=H)continue;
   const a=(sy*W+sx)*4,b=(y*W+x)*4;
   base.copy(f,b,a,a+4);
  }
  if(!f.subarray(65*D*W*4).equals(base.subarray(65*D*W*4)))throw Error('Foot drift '+kind);
  return f;
 });
 if(!frames[0].equals(frames.at(-1)))throw Error('Loop seam '+kind);
 if(new Set(frames.map(f=>f.toString('base64'))).size<4)throw Error('Static loop '+kind);
 const combined=Buffer.alloc(W*frames.length*H*4);
 for(let i=0;i<frames.length;i++)for(let y=0;y<H;y++)
  frames[i].copy(combined,(y*W*frames.length+i*W)*4,y*W*4,(y+1)*W*4);
 mag(['-size',W*frames.length+'x'+H,'-depth','8','rgba:-','PNG32:'+atlas],{input:combined});
 framesByKind[kind]=frames.map((f,i)=>{
  const p=join(tmp,kind+i+'.png');
  mag(['-size',W+'x'+H,'-depth','8','rgba:-','PNG32:'+p],{input:f});return p;
 });
 console.log(kind,frames.length,'frames; 8 FPS; planted soles and identical endpoints verified');
}
const ix=process.argv.indexOf('--preview');
if(ix!==-1){
 const output=process.argv[ix+1], sequence=[];
 for(let i=0;i<48;i++){
  const paths=Object.keys(plans).filter(k=>k!=='commander').map(k=>framesByKind[k][(i+plans[k].phase)%framesByKind[k].length]);
  const p=join(tmp,'preview'+i+'.png');
  mag([...paths,'+append','+repage','-background','#343038','-alpha','remove','-filter','point','-resize','300%','-gravity','north','-splice','0x32','+repage','-fill','#F2DFC0','-font','DejaVu-Sans','-pointsize','16','-gravity','northwest','-annotate','+75+7','SWORDSMAN','-annotate','+356+7','SHIELD BEARER','-annotate','+680+7','ARCHER',p]);
  sequence.push(p);
 }
 mag(['-loop','0',...sequence.flatMap((p,i)=>['-delay',i%2?'13':'12',p]),'-layers','Optimize',output]);
}
rmSync(tmp,{recursive:true,force:true});
