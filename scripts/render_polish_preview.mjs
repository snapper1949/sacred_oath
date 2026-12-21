// Technical contact-sheet animation of actual packed sprites, not engine capture.
import {execFileSync} from 'node:child_process';
import {mkdtempSync,rmSync} from 'node:fs';
import {join,dirname} from 'node:path';
import {tmpdir} from 'node:os';
import {fileURLToPath} from 'node:url';
const root=join(dirname(fileURLToPath(import.meta.url)),'..'),art=join(root,'assets/hd/sprites');
const temp=mkdtempSync(join(tmpdir(),'sacred-polish-preview-'));
const output=process.argv[2];if(!output)throw Error('Supply GIF output path');
const mag=(...args)=>execFileSync('magick',args);
const labels=['CHARGED STRIKE','FINISHING STRIKE','LANDING'];
const get=(clip,frame,file)=>mag(join(art,clip+'.png'),'-crop','192x160+'+frame*192+'+0','+repage',file);
const paths=[];
for(let i=0;i<34;i++){
 const t=i*0.065;
 const charge=t<0.65?['charge_hold',Math.min(3,Math.floor(t/0.65*4))]:t<1.37?['charged_release',t<0.93?0:Math.min(3,1+Math.floor(Math.pow((t-0.93)/0.44,1.25)*3))]:['idle',0];
 const fin=t<0.65?['idle',0]:t<1.17?['finishing_cut',t<0.80?0:Math.min(3,1+Math.floor(Math.pow((t-0.80)/0.37,1.25)*3))]:['idle',0];
 const land=t<0.65?['landing',0]:t<0.84?['landing',t<0.73?1:t<0.80?2:3]:['idle',0];
 const args=['-size','576x190','xc:#222a32','-fill','#171c22','-draw','rectangle 0,165 575,189',
 '-stroke','#59606b','-strokewidth','1','-draw','line 0,165 575,165 line 192,24 192,175 line 384,24 384,175','+stroke'];
 for(const [n,pose] of [charge,fin,land].entries()){
  const file=join(temp,'p'+n+'.png');get(pose[0],pose[1],file);
  const y=n===2&&t<0.65?29-Math.floor(30*(1-t/0.65)):29;
  args.push(file,'-geometry','+'+n*192+'+'+Math.max(0,y),'-composite');
 }
 args.push('-font','DejaVu-Sans-Bold','-pointsize','12','-fill','#e9d9ba','-gravity','NorthWest');
 for(let n=0;n<3;n++)args.push('-annotate','+'+(n*192+12)+'+10',labels[n]);
 const path=join(temp,'frame'+i+'.png');mag(...args,path);paths.push(path);
}
mag('-loop','0',...paths.flatMap((p,i)=>['-delay',i===paths.length-1?'28':'7',p]),'-layers','Optimize',output);
rmSync(temp,{recursive:true,force:true});
