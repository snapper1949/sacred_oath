// Offline render of actual packed game art and illustrative collision debris.
// Not an engine capture. Mirrors the light1/light2 attack-contact timeline.
import {execFileSync} from 'node:child_process';
import {mkdtempSync,rmSync} from 'node:fs';
import {tmpdir} from 'node:os';
import {dirname,join} from 'node:path';
import {fileURLToPath} from 'node:url';
const root=join(dirname(fileURLToPath(import.meta.url)),'..'),a=join(root,'assets/hd');
const tmp=mkdtempSync(join(tmpdir(),'sacred-props-preview-')),output=process.argv[2];if(!output)throw Error('Output GIF path required');
const mag=(...args)=>execFileSync('magick',args);
const bg=join(tmp,'base.png'),tile=join(tmp,'tile.png'),mid=join(tmp,'mid.png');
mag(join(a,'level/mid.png'),'-channel','R','-evaluate','multiply','0.73','+channel','-channel','G','-evaluate','multiply','0.68','+channel','-channel','B','-evaluate','multiply','0.70','+channel',mid);
mag(join(a,'level/masonry.png'),'-modulate','84,86,100',tile);
mag(join(a,'level/far.png'),'-crop','640x360+0+48','+repage',mid,'-geometry','+0-156','-composite',tile,'-geometry','+0+288','-composite',tile,'-geometry','+288+288','-composite',tile,'-geometry','+576+288','-composite',bg);
const prop=(kind,w,h,frame,path)=>mag(join(a,'props/'+kind+'.png'),'-crop',w+'x'+h+'+'+w*frame+'+0','+repage','-modulate','83,89,100',path);
const actor=(clip,frame,path)=>mag(join(a,'sprites/'+clip+'.png'),'-crop','192x160+'+frame*192+'+0','+repage',path);
const frameAt=(t,duration,contact,active,count)=>t<contact?Math.min(active-1,Math.floor(Math.pow(t/contact,1.22)*active)):Math.min(count-1,active+Math.floor(Math.pow(Math.min(1,(t-contact)/(duration-contact)),1.25)*(count-active)));
const bar=join(tmp,'barrel.png'),door=join(tmp,'door.png'),barr=join(tmp,'barricade.png');
prop('barrel',40,50,0,bar);prop('door',70,94,0,door);prop('barricade',74,60,0,barr);
const frames=[];
for(let i=0;i<38;i++){
 const t=i*0.045;
 const c=t<0.08?['idle',0]:t<0.48?['light1',frameAt(t-.08,.40,.15,4,8)]:t<0.78?['light2',frameAt(t-.48,.30,.10,3,6)]:['idle',0];
 const hero=join(tmp,'hero.png'),crate=join(tmp,'crate.png');
 actor(c[0],c[1],hero);
 const args=[bg,bar,'-geometry','+390+238','-composite',door,'-geometry','+505+194','-composite',barr,'-geometry','+48+228','-composite',hero,'-geometry','+124+152','-composite'];
 if(t<0.58){
  prop('crate',46,46,t>=0.23?1:0,crate);
  args.push(crate,'-geometry','+277+242','-composite');
 }
 // Show a short directional sword ribbon synced to each contact.
 for(const hit of [0.23,0.58]){
  let age=t-hit;
  if(age>=0&&age<.20){
   const q=age/.20,progress=Math.min(1,q/.42),start=-1.20+Math.max(0,(q-.45)/.55)*.85,end=-1.0+2.2*progress,fade=Math.max(0,1-q);
   const rev=hit>0.4?-1:1;
   const pts=[];
   for(let j=0;j<=16;j++){let u=j/16,ang=(start+(end-start)*u)*rev;pts.push(Math.round(226+Math.cos(ang)*78)+','+Math.round(240+Math.sin(ang)*78));}
   for(let j=16;j>=0;j--){let u=j/16,ang=(start+(end-start)*u)*rev,r=78-10*Math.sin(Math.PI*u);pts.push(Math.round(226+Math.cos(ang)*r)+','+Math.round(240+Math.sin(ang)*r));}
   args.push('-fill','rgba(255,203,104,'+fade*.84+')','-draw','polygon '+pts.join(' '));
  }
 }
 for(const [hit,n] of [[.23,4],[.58,14]]){
  let age=t-hit;
  if(age<0||age>1.12)continue;
  for(let j=0;j<n;j++){
   let x=300+(j*17%28-14)+(18+j*29%104)*age,y=263+(j*23%22-11)-(70+j*13%91)*age+260*age*age;
   if(y>286)y=286;
   let w=2+j%5;
   args.push('-fill',['#805238','#bd8a57','#735037','#dfb276'][j%4],'-draw','rectangle '+Math.round(x)+','+Math.round(y)+' '+Math.round(x+w)+','+Math.round(y+2));
  }
 }
 const path=join(tmp,'f'+i+'.png');mag(...args,path);frames.push(path);
}
mag('-loop','0',...frames.flatMap((p,i)=>['-delay',i===frames.length-1?'25':'5',p]),'-layers','Optimize',output);
rmSync(tmp,{recursive:true,force:true});
