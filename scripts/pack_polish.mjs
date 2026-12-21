/* Pack four generated, transparent key-pose strips at both project densities.
   A single source-to-world scale keeps the standing body and crouches consistent. */
import {execFileSync} from 'node:child_process';
import {mkdtempSync,rmSync,readFileSync,writeFileSync} from 'node:fs';
import {join,dirname} from 'node:path';
import {tmpdir} from 'node:os';
import {fileURLToPath} from 'node:url';
const root=join(dirname(fileURLToPath(import.meta.url)),'..');
const tmp=mkdtempSync(join(tmpdir(),'sacred-polish-'));
const mag=(...args)=>execFileSync('magick',args,{encoding:'utf8'}).trim();
const clean=join(tmp,'clean.png');
mag(join(root,'source_art','combat_polish.png'),'-channel','A','-threshold','90%','+channel','PNG32:'+clean);
const [w,h]=mag('identify','-format','%w %h',clean).split(' ').map(Number);
const frames=[];
for(let r=0;r<4;r++){
 const row=[];
 for(let c=0;c<4;c++){
  const x=Math.round(c*w/4),y=Math.round(r*h/4),cw=Math.round((c+1)*w/4)-x,ch=Math.round((r+1)*h/4)-y;
  const crop=join(tmp,r+'-'+c+'.png');
  mag(clean,'-crop',cw+'x'+ch+'+'+x+'+'+y,'+repage',crop);
  const b=mag(crop,'-alpha','extract','-format','%@','info:').match(/(\d+)x(\d+)\+(\d+)\+(\d+)/);
  if(!b)throw Error('Empty frame');
  row.push({crop,w:+b[1],h:+b[2],x:+b[3],y:+b[4],anchor:cw/2});
 }
 frames.push(row);
}
const scale=49/((frames[0][0].h+frames[1][3].h+frames[3][3].h+frames[2][3].h)/4);
for(const D of [1,2]){
 const out=join(root,D===2?'assets/hd/sprites':'assets/sprites');
 const manifest=JSON.parse(readFileSync(join(out,'manifest.json'),'utf8'));
 for(const [r,[name,fps]] of [['charge_hold',6.15],['charged_release',5.55],['finishing_cut',7.69],['landing',20]].entries()){
  const cells=[];
  for(let c=0;c<4;c++){
   const f=frames[r][c],body=join(tmp,'body.png'),cell=join(tmp,D+'-'+name+c+'.png');
   const nw=Math.round(f.w*scale*D),nh=Math.round(f.h*scale*D);
   const dx=Math.round((48+(f.x-f.anchor)*scale)*D),dy=68*D-nh;
   if(dx<0||dy<0||dx+nw>96*D)throw Error('Frame outside cell '+name+c);
   mag(f.crop,'-crop',f.w+'x'+f.h+'+'+f.x+'+'+f.y,'+repage','-filter','point','-resize',nw+'x'+nh+'!',body);
   mag('-size',96*D+'x'+80*D,'xc:none',body,'-geometry','+'+dx+'+'+dy,'-composite','PNG32:'+cell);
   cells.push(cell);
  }
  mag(...cells,'+append','PNG32:'+join(out,name+'.png'));
  manifest.animations[name]={file:name+'.png',count:4,fps,loop:false};
 }
 writeFileSync(join(out,'manifest.json'),JSON.stringify(manifest,null,2)+'\n');
}
rmSync(tmp,{recursive:true,force:true});
