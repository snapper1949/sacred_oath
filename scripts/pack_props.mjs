// Technical atlas compilation from the original generated prop art.
import {execFileSync} from 'node:child_process';
import {mkdtempSync,mkdirSync,rmSync} from 'node:fs';
import {tmpdir} from 'node:os';
import {dirname,join} from 'node:path';
import {fileURLToPath} from 'node:url';
const root=join(dirname(fileURLToPath(import.meta.url)),'..');
const out=join(root,'assets/hd/props');mkdirSync(out,{recursive:true});
const tmp=mkdtempSync(join(tmpdir(),'sacred-props-'));
const mag=(...args)=>execFileSync('magick',args,{encoding:'utf8'}).trim();
const clean=join(tmp,'mask.png');
mag(join(root,'source_art/fortress_props.png'),'-channel','A','-threshold','95%','+channel','PNG32:'+clean);
const [W,H]=mag('identify','-format','%w %h',clean).split(' ').map(Number);
for(const [c,[kind,w,h]] of [['crate',23,23],['barrel',20,25],['door',35,47],['barricade',37,30]].entries()){
 const frames=[];
 for(let r=0;r<2;r++){
  const x=Math.round(c*W/4),y=Math.round(r*H/2),cw=Math.round((c+1)*W/4)-x,ch=Math.round((r+1)*H/2)-y;
  const crop=join(tmp,'raw'+r+'.png');mag(clean,'-crop',cw+'x'+ch+'+'+x+'+'+y,'+repage',crop);
  const box=mag(crop,'-alpha','extract','-format','%@','info:');
  const b=box.match(/(\d+)x(\d+)\+(\d+)\+(\d+)/);
  if(!b)throw Error('Missing '+kind+' '+r);
  const trimmed=join(tmp,'trim'+r+'.png');mag(crop,'-crop',box,'+repage',trimmed);
  frames.push({file:trimmed,w:+b[1],h:+b[2]});
 }
 const s=Math.min(w*2/Math.max(...frames.map(f=>f.w)),h*2/Math.max(...frames.map(f=>f.h)));
 const cells=[];
 for(const [i,f] of frames.entries()){
  const cell=join(tmp,'cell'+i+'.png'),scaled=join(tmp,'scaled'+i+'.png');
  const rw=Math.round(f.w*s),rh=Math.round(f.h*s);
  mag(f.file,'-filter','point','-resize',rw+'x'+rh+'!',scaled);
  // Foot baseline is identical across both states, with fixed pixel cell size.
  mag('-size',w*2+'x'+h*2,'xc:none',scaled,'-geometry','+'+Math.round((w*2-rw)/2)+'+'+(h*2-rh),'-composite','PNG32:'+cell);
  cells.push(cell);
 }
 mag(...cells,'+append','PNG32:'+join(out,kind+'.png'));
}
rmSync(tmp,{recursive:true,force:true});
