// Pixel-locked idle weight transfer from one stable source pose.
// The foot contact row and world/root/collision registration never move.
// Usage: node scripts/refine_idle.mjs
import {execFileSync} from 'node:child_process';
import {readFileSync,writeFileSync} from 'node:fs';
import {dirname,join} from 'node:path';
import {fileURLToPath} from 'node:url';
const D=process.argv.includes('--hd')?2:1;
const root=join(dirname(fileURLToPath(import.meta.url)),D===2?'../assets/hd/sprites':'../assets/sprites');
const atlas=join(root,'idle.png'), basePath=join(root,'idle_base.png');
const W=96*D,H=80*D;
const mag=(a,opts={})=>execFileSync('magick',a,opts);
if(process.argv.includes('--capture-base')){
 mag([atlas,'-crop',W+'x'+H+'+0+0','+repage','PNG32:'+basePath]);
}
const base=mag([basePath,'-depth','8','rgba:-'],{maxBuffer:W*H*4+100});
if(base.length!==W*H*4)throw Error('Unexpected base dimensions');
// Ease weight forward onto the front leg, drift through center, then settle
// onto the rear leg and return to neutral. Cape follows with a slight lag.
const weights=[0,1,1,2,2,1,0,-1,-2,-2,-1,0];
const breaths=[0,0,0,1,1,1,1,1,0,0,0,0];
const capes=[0,0,1,1,2,2,1,1,0,-1,-1,0];
// Reach full leg extension as the hips pass over the middle; settle on each foot.
const rises=[2,1,1,0,0,1,2,1,0,0,1,2];
const frames=weights.map((weight,i)=>{
 const dest=Buffer.alloc(base.length);
 for(let y=0;y<H;y++)for(let x=0;x<W;x++){
  // Let the weight travel through the shin and ankle. Keep the two contact
  // rows (66-67) and the toe/heel base unchanged. Inverse mapping avoids holes.
  const yy=Math.floor(y/D);
  const support=yy<=52?1:yy<=59?1-(yy-52)*0.035:yy<=64?0.72-(yy-59)*0.065:yy===65?0.15:0;
  const sx=x-Math.sign(weight)*D*Math.round(Math.abs(weight)*support);
  if(sx<0||sx>=W)continue;
  // Raise the pelvis and torso by up to two pixels as the legs extend.
  // Stretch the legs gradually toward the fixed ankle/sole contact.
  const extension=Math.max(0,Math.min(1,(65-yy)/17));
  const breath=yy<45?breaths[i]*(1-rises[i]/2)*Math.min(1,(45-yy)/13):0;
  let sy=y+D*Math.round(rises[i]*extension+breath);
  // Secondary movement is restricted to the cape's trailing edge.
  if(sx<35*D && yy>=34 && yy<57){
   const taper=Math.min(1,Math.max(0,(35-Math.floor(sx/D))/12));
   sy+=D*Math.round(capes[i]*taper);
  }
  if(sy<0||sy>=H)continue;
  const a=(sy*W+sx)*4,b=(y*W+x)*4;
  base.copy(dest,b,a,a+4);
 }
 return dest;
});
const combined=Buffer.alloc(W*frames.length*H*4);
for(let i=0;i<frames.length;i++)for(let y=0;y<H;y++)
 frames[i].copy(combined,(y*W*frames.length+i*W)*4,y*W*4,(y+1)*W*4);
mag(['-size',W*frames.length+'x'+H,'-depth','8','rgba:-','PNG32:'+atlas],{input:combined});
const manifest=JSON.parse(readFileSync(join(root,'manifest.json'),'utf8'));
manifest.animations.idle.count=frames.length;
manifest.animations.idle.fps=8;
manifest.animations.idle.loop=true;
writeFileSync(join(root,'manifest.json'),JSON.stringify(manifest,null,2)+'\n');
// Regression: soles stay planted while the ankles articulate.
for(const frame of frames){
 if(!frame.subarray(65*D*W*4).equals(base.subarray(65*D*W*4)))throw Error('Foot registration changed');
}
if(!frames[0].equals(frames.at(-1)))throw Error('Loop endpoints differ');
// At center the visible hood rises; at either extreme the body settles.
const top=(frame)=>{for(let y=0;y<H;y++)for(let x=42*D;x<58*D;x++)if(frame[(y*W+x)*4+3]>127)return y;return H;};
if(!(top(frames[0])<top(frames[3])&&top(frames[6])<top(frames[8])))throw Error('Missing rise at midpoint');
if(frames[3].equals(frames[8]))throw Error('Missing body weight transfer');
const ankle=(frame)=>frame.subarray(62*D*W*4,65*D*W*4);
if(ankle(frames[3]).equals(ankle(base))||ankle(frames[8]).equals(ankle(base))||ankle(frames[3]).equals(ankle(frames[8])))throw Error('Missing ankle articulation');
console.log('Idle: 12 frames, 8 fps; torso sway +/-2px; ankle shift +/-1px; midpoint rise 2px; sole pixels fixed; identical wrap endpoints.');
