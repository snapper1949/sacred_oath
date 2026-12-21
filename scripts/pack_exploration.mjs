// Compile original generated exploration assets into pixel-registered game textures.
import {execFileSync} from 'node:child_process';
import {mkdtempSync,mkdirSync,rmSync} from 'node:fs';
import {tmpdir} from 'node:os';
import {dirname,join} from 'node:path';
import {fileURLToPath} from 'node:url';
const root=join(dirname(fileURLToPath(import.meta.url)),'..'),out=join(root,'assets/hd/exploration');mkdirSync(out,{recursive:true});
const tmp=mkdtempSync(join(tmpdir(),'sacred-exploration-'));
const mag=(...args)=>execFileSync('magick',args,{encoding:'utf8'}).trim();
const clean=join(tmp,'clean.png');
mag(join(root,'source_art/fortress_exploration.png'),'-channel','A','-threshold','95%','+channel','PNG32:'+clean);
const [W,H]=mag('identify','-format','%w %h',clean).split(' ').map(Number);
for(const [i,[kind,w,h]] of [['closed',44,32],['open',44,38],['sealed',84,78],['recess',84,78],['cross',20,26],['reliquary',24,24],['health',20,24],['stamina',20,24]].entries()){
 const x=Math.round((i%4)*W/4),endX=Math.round((i%4+1)*W/4);
 const y=Math.round(Math.floor(i/4)*H/2),endY=Math.round((Math.floor(i/4)+1)*H/2);
 const crop=join(tmp,kind+'.png');
 mag(clean,'-crop',(endX-x)+'x'+(endY-y)+'+'+x+'+'+y,'+repage',crop);
 const b=mag(crop,'-alpha','extract','-format','%@','info:');
 if(!/^\d+x\d+\+\d+\+\d+$/.test(b))throw Error('Empty '+kind);
 mag(crop,'-crop',b,'+repage','-filter','point','-resize',w+'x'+h+'!','PNG32:'+join(out,kind+'.png'));
}
rmSync(tmp,{recursive:true,force:true});
