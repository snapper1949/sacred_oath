// Offline asset composite preview (not an engine screenshot). Run with a GIF output path.
import {execFileSync} from 'node:child_process';
import {mkdtempSync,rmSync} from 'node:fs';
import {join,dirname} from 'node:path';
import {fileURLToPath} from 'node:url';
import {tmpdir} from 'node:os';
const root=join(dirname(fileURLToPath(import.meta.url)),'..'),a=join(root,'assets/hd'),tmp=mkdtempSync(join(tmpdir(),'sacred-oath-preview-'));
const output=process.argv[2];if(!output)throw Error('Provide output GIF path');
const mag=(...args)=>execFileSync('magick',args);
const bg=join(tmp,'base.png'), tile=join(tmp,'tile.png'), mid=join(tmp,'mid.png');
mag(join(a,'level/mid.png'),'-channel','R','-evaluate','multiply','0.73','+channel','-channel','G','-evaluate','multiply','0.68','+channel','-channel','B','-evaluate','multiply','0.70','+channel',mid);
mag(join(a,'level/masonry.png'),'-modulate','84,86,100',tile);
mag(join(a,'level/far.png'),'-crop','640x360+0+48','+repage',mid,'-geometry','+0-156','-composite',tile,'-geometry','+0+288','-composite',tile,'-geometry','+288+288','-composite',tile,'-geometry','+576+288','-composite',bg);
const actor=(atlas,frame,path,flip=false)=>mag(atlas,'-crop','192x160+'+frame*192+'+0','+repage',...(flip?['-flop']:[]),path);
const p={x:256,y:240},r=86;
const pts=(start,end,radius,thickness)=>{
 const q=[];
 for(let i=0;i<=20;i++){let t=i/20,ang=start+(end-start)*t;q.push([Math.round(p.x+Math.cos(ang)*radius),Math.round(p.y+Math.sin(ang)*radius)]);}
 for(let i=20;i>=0;i--){let t=i/20,ang=start+(end-start)*t,k=radius-thickness*Math.pow(Math.max(0,Math.sin(Math.PI*t)),.65);q.push([Math.round(p.x+Math.cos(ang)*k),Math.round(p.y+Math.sin(ang)*k)]);}
 return q.map(x=>x.join(',')).join(' ');
};
const seq=[];
for(let i=0;i<24;i++){
 const t=i/24, age=t-.30, frame=Math.min(7,Math.floor(t*10.666667)), knight=join(tmp,'knight.png'),enemy=join(tmp,'enemy.png'),path=join(tmp,'f'+i+'.png');
 actor(join(a,'sprites/heavy.png'),frame,knight);
 actor(join(a,'enemies/swordsman_'+(age>=0&&age<.29?'hurt':'idle')+'.png'),age>=0&&age<.29?0:0,enemy,true);
 const args=[bg,knight,'-geometry','+154+152','-composite',enemy,'-geometry','+232+152','-composite'];
 if(age>=0&&age<.31){
  const q=age/.31,fade=Math.max(0,1-Math.max(0,q-.25)/.75),progress=Math.min(1,q/.42),start=-1.55+1.15*Math.max(0,(q-.45)/.55),end=-1.30+2.85*progress,rad=r+5*progress;
  for(const [radius,width,color] of [[rad+4,25,'rgba(243,61,31,'+fade*.62+')'],[rad,18,'rgba(255,148,43,'+fade*.86+')'],[rad-2,11,'rgba(255,225,140,'+fade*.96+')'],[rad-1,3,'rgba(255,250,220,'+fade+')'],[rad-18,5,'rgba(255,179,79,'+fade*.57+')']]){
   args.push('-fill',color,'-draw','polygon '+pts(start,end,radius,width));
  }
  for(let k=0;k<24;k++){
   const theta=-1.55+3.10*((k*37%101)/100),speed=70+(k*29%160),x=328+Math.cos(theta)*speed*age,y=240+Math.sin(theta)*speed*age+180*age*age;
   args.push('-stroke','rgba(255,218,157,'+fade+')','-strokewidth','2','-draw','line '+Math.round(x)+','+Math.round(y)+' '+Math.round(x-Math.cos(theta)*7)+','+Math.round(y-Math.sin(theta)*7));
  }
 }
 mag(...args,path);
 seq.push(path);
}
mag('-loop','0',...seq.flatMap((p,i)=>['-delay',i===23?'32':'4',p]),'-layers','Optimize',output);
rmSync(tmp,{recursive:true,force:true});
