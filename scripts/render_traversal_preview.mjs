// Offline demonstration of the real packed art; not a game capture.
import {execFileSync} from 'node:child_process';
import {mkdtempSync,rmSync} from 'node:fs';
import {tmpdir} from 'node:os';
import {dirname,join} from 'node:path';
import {fileURLToPath} from 'node:url';
const root=join(dirname(fileURLToPath(import.meta.url)),'..'),a=join(root,'assets/hd');
const tmp=mkdtempSync(join(tmpdir(),'sacred-traversal-preview-')),out=process.argv[2];if(!out)throw Error('Output GIF path required');
const mag=(...args)=>execFileSync('magick',args);
const bg=join(tmp,'base.png'),tile=join(tmp,'tile.png'),left=join(tmp,'left.png'),right=join(tmp,'right.png'),mid=join(tmp,'mid.png'),bridge=join(tmp,'bridge.png');
mag(join(a,'level/mid.png'),'-channel','R','-evaluate','multiply','0.73','+channel','-channel','G','-evaluate','multiply','0.68','+channel','-channel','B','-evaluate','multiply','0.70','+channel',mid);
mag(join(a,'level/masonry.png'),'-modulate','84,86,100',tile);
mag(tile,'-crop','282x72+0+0','+repage',left);
mag(tile,'-crop','282x72+0+0','+repage',right);
mag(join(a,'level/far.png'),'-crop','640x360+0+48','+repage',mid,'-geometry','+0-156','-composite',left,'-geometry','+0+288','-composite',right,'-geometry','+358+288','-composite',bg);
mag(join(a,'traversal/bridge.png'),'-modulate','86,86,100',bridge);
const frames=[];
for(let i=0;i<36;i++){
 const t=i*.055;
 const jumping=t>=.52&&t<1.16;
 const u=Math.max(0,Math.min(1,(t-.52)/.64));
 const x=jumping?320+u*100:t>=1.16?420:320;
 const y=jumping?288-108*4*u*(1-u):288;
 const clip=jumping?'jump':t>=1.16&&t<1.32?'landing':'idle';
 const frame=jumping?(u<.25?1:u<.43?2:u<.60?3:4):clip==='landing'?2:Math.floor(t*8)%12;
 const hero=join(tmp,'hero.png');
 mag(join(a,'sprites/'+clip+'.png'),'-crop','192x160+'+(frame*192)+'+0','+repage',hero);
 const args=[bg];
 if(t<.88){
  const shift=Math.round(Math.sin(t*78)*Math.min(2.4,t*6));
  const mod=join(tmp,'flash.png');mag(bridge,'-modulate',Math.floor(t*15)%2===0?'112,93,100':'86,86,100',mod);
  args.push(mod,'-geometry','+'+(282+shift)+'+288','-composite');
 }else if(t<1.53){
  let age=t-.88;
  for(let j=0;j<6;j++){
   let px=288+j*12+(j-2.5)*26*age,py=290-(18+j%3*9)*age+310*age*age;
   args.push('-fill','#9c724c','-draw','rectangle '+Math.round(px)+','+Math.round(py)+' '+Math.round(px+11)+','+Math.round(py+9));
  }
 }
 args.push(hero,'-geometry','+'+Math.round(x-96)+'+'+Math.round(y-136),'-composite');
 const dest=join(tmp,'f'+i+'.png');mag(...args,dest);frames.push(dest);
}
mag('-loop','0',...frames.flatMap((f,i)=>['-delay',i===frames.length-1?'25':'5',f]),'-layers','Optimize',out);
rmSync(tmp,{recursive:true,force:true});
