// Offline atlas preview of the original and corrected guard state timelines.
import {execFileSync} from 'node:child_process';
import {mkdtempSync,rmSync} from 'node:fs';
import {tmpdir} from 'node:os';
import {join,dirname} from 'node:path';
import {fileURLToPath} from 'node:url';
const root=join(dirname(fileURLToPath(import.meta.url)),'..'),art=join(root,'assets/hd/sprites');
const tmp=mkdtempSync(join(tmpdir(),'sacred-guard-'));
const output=process.argv[2];if(!output)throw Error('Supply output GIF path');
const mag=(...args)=>execFileSync('magick',args);
const files=[];
for(let i=0;i<42;i++){
 const t=i*0.045;
 const original=t<1.20?['block',Math.min(5,Math.floor(t*18))]:['idle',0];
 const fixed=t<1.20?['block',Math.min(3,Math.floor(t/0.045))]:t<1.36?['block',Math.max(0,3-Math.floor((t-1.20)/0.04))]:['idle',0];
 const impact=t>=0.63&&t<0.77?['block',t<0.70?4:5]:fixed;
 const args=['-size','576x205','xc:#252d35','-fill','#151c23','-draw','rectangle 0,170 575,204','-stroke','#535d65','-strokewidth','1','-draw','line 0,170 575,170 line 192,32 192,170 line 384,32 384,170','+stroke'];
 for(const [n,pose] of [original,fixed,impact].entries()){
  const part=join(tmp,'part'+n+'.png');
  mag(join(art,pose[0]+'.png'),'-crop','192x160+'+pose[1]*192+'+0','+repage',part);
  args.push(part,'-geometry','+'+(n*192)+'+34','-composite');
 }
 args.push('-font','DejaVu-Sans-Bold','-pointsize','12','-gravity','NorthWest','-fill','#eadcc5',
 '-annotate','+12+12','BEFORE: HOLD','-annotate','+204+12','FIXED: HOLD','-annotate','+396+12','FIXED: REAL HIT');
 args.push('-font','DejaVu-Sans','-pointsize','11','-fill','#d3c5af',
 '-annotate','+12+181',t>=1.20?'RELEASE':t>=4/18?'FALSE RECOIL':'RAISE',
 '-annotate','+204+181',t>=1.36?'IDLE':t>=1.20?'RELEASE':t>=0.135?'STABLE GUARD':'RAISE',
 '-annotate','+396+181',t>=0.63&&t<0.77?'IMPACT RECOIL':t>=1.36?'IDLE':t>=1.20?'RELEASE':t>=0.135?'STABLE GUARD':'RAISE');
 const path=join(tmp,'f'+i+'.png');mag(...args,path);files.push(path);
}
mag('-loop','0',...files.flatMap((p,i)=>['-delay',i===files.length-1?'32':'5',p]),'-layers','Optimize',output);
rmSync(tmp,{recursive:true,force:true});
