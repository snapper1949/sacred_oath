// Schematic of the actual expanded level data, drawn with packed game sprites.
// Horizontal positions are scaled proportionally; elevation is exaggerated.
import {execFileSync} from 'node:child_process';
import {mkdtempSync,readFileSync,rmSync} from 'node:fs';
import {tmpdir} from 'node:os';
import {dirname,join} from 'node:path';
import {fileURLToPath} from 'node:url';
const root=join(dirname(fileURLToPath(import.meta.url)),'..'),a=join(root,'assets/hd'),tmp=mkdtempSync(join(tmpdir(),'sacred-map-')),out=process.argv[2];
if(!out)throw Error('Output path required');
const mag=(...args)=>execFileSync('magick',args);
const src=readFileSync(join(root,'scripts/level.gd'),'utf8');
const names=JSON.parse(src.match(/const STAGE_NAMES=(\[.*\])/)[1]);
const rows=JSON.parse(src.match(/const ENCOUNTERS=(\[[\s\S]*?\])\nconst TOTAL_DEFENDERS/)[1]);
const icons={};
for(const k of ['swordsman','shield','archer','commander']){
 const p=join(tmp,k+'.png');
 mag(join(a,'enemies',k+'_idle.png'),'-crop','192x160+0+0','+repage','-filter','point','-resize','96x80!',p);icons[k]=p;
}
const barrel=join(tmp,'barrel.png'),trap=join(tmp,'trap.png');
mag(join(a,'props/barrel.png'),'-crop','40x50+0+0','+repage','-filter','point','-resize','20x25!',barrel);
mag(join(a,'traversal/trap.png'),'-filter','point','-resize','28x14!',trap);
const W=1710,H=640,s=.55,x0=65;
const args=['-size',W+'x'+H,'xc:#1b181a','-font','DejaVu-Sans'];
const rectangle=(x,y,w,h,fill)=>args.push('-fill',fill,'-stroke','none','-draw',`rectangle ${Math.round(x)},${Math.round(y)} ${Math.round(x+w)},${Math.round(y+h)}`);
const label=(x,y,text,size,fill='#ddc9a6',font='DejaVu-Sans')=>args.push('-font',font,'-fill',fill,'-stroke','none','-pointsize',String(size),'-annotate',`+${Math.round(x)}+${Math.round(y)}`,text);
const composite=(path,x,y)=>args.push(path,'-geometry',`+${Math.round(x)}+${Math.round(y)}`,'-composite');
label(65,52,'SACRED OATH',34,'#f4dfb6','DejaVu-Serif-Bold');
label(65,82,'THE FALLEN FORTRESS  /  EXPANDED LEVEL PLAN',18,'#be9b64');
label(1130,49,'5,760 world units  ·  8 sectors',23,'#f4dfb6');
label(1130,80,'25 defenders   |   22 barrels   |   14 traps',17,'#bfa784');
for(let i=0;i<8;i++){
 const row=Math.floor(i/4), col=i%4, left=x0+col*720*s, ground=255+row*238, top=116+row*238;
 rectangle(left,top,720*s-2,ground-top+19,i===7?'#3b2524':i%2===0?'#302725':'#282322');
 rectangle(left,ground,720*s-2,19,'#78543a');
 rectangle(left,ground,720*s-2,2,'#b48b60');
 label(left+13,top+23,String(i+1).padStart(2,'0')+'  '+names[i],17,'#e9d1a8','DejaVu-Sans-Bold');
 label(left+13,top+45, i===7?'Commander  ·  28 HP  ·  Phase II at 14 HP':rows[i].length+' defenders',13,'#ba9f7d');
 const sx=x=>left+(x-i*720)*s;
 if(i<7){
   for(const v of [100,404,650])composite(barrel,sx(i*720+v)-10,ground-25);
   for(const v of [250,604])composite(trap,sx(i*720+v)-14,ground-14);
   const gate=sx((i+1)*720-18);
   rectangle(gate,ground-54,5,54,'#141214');
   for(let y=ground-50;y<ground;y+=9)rectangle(gate-1,y,7,2,'#c29a65');
 }else composite(barrel,sx(5205)-10,ground-25);
 for(const [x,y,k] of rows[i]){
   let elevation=y<144?43:0;
   if(elevation)rectangle(sx(x)-17,ground-elevation,34,4,'#b78c5e');
   composite(icons[k],sx(x)-48,ground-elevation-68);
 }
 // checkpoint flag at exact baseline
 const cp=sx(i*720+55);
 rectangle(cp,ground-30,2,30,'#caa575');rectangle(cp+2,ground-30,12,9,'#e8cfad');rectangle(cp+7,ground-30,2,9,'#a63c38');
}
label(65,303,'CONTINUE TO SECTOR 05  →',15,'#c19b67','DejaVu-Sans-Bold');
label(65,542,'LEGEND',14,'#be9b64','DejaVu-Sans-Bold');
let lx=65;
for(const [k,word] of [['swordsman','Swordsman'],['shield','Shield bearer'],['archer','Elevated archer'],['commander','Commander']]){
 composite(icons[k],lx-12,546);label(lx+77,594,word,15);lx+=240;
}
composite(barrel,lx,572);label(lx+28,594,'Barrel',15);lx+=145;
composite(trap,lx,580);label(lx+36,594,'Floor trap',15);lx+=168;
rectangle(lx,569,3,30,'#caa575');rectangle(lx+3,569,12,9,'#e8cfad');label(lx+24,594,'Checkpoint',15);
label(65,624,'Actual encounter positions shown to scale horizontally. Vertical placement exaggerated for readability.',13,'#a58d74');
args.push(out);mag(...args);rmSync(tmp,{recursive:true,force:true});
