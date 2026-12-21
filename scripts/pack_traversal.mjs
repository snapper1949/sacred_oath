// Compile original generated traversal assets into pixel-registered game textures.
import {execFileSync} from 'node:child_process';
import {mkdtempSync,mkdirSync,rmSync} from 'node:fs';
import {tmpdir} from 'node:os';
import {dirname,join} from 'node:path';
import {fileURLToPath} from 'node:url';
const root=join(dirname(fileURLToPath(import.meta.url)),'..'),out=join(root,'assets/hd/traversal');mkdirSync(out,{recursive:true});
const tmp=mkdtempSync(join(tmpdir(),'sacred-traversal-'));
const mag=(...args)=>execFileSync('magick',args,{encoding:'utf8'}).trim();
const clean=join(tmp,'clean.png');
mag(join(root,'source_art/fortress_traversal.png'),'-channel','A','-threshold','95%','+channel','PNG32:'+clean);
const [W,H]=mag('identify','-format','%w %h',clean).split(' ').map(Number);
for(const [i,[kind,w,h]] of [['bridge',76,16],['stone',72,18],['lift',60,16],['rock',40,36],['rubble',48,12],['trap',56,28]].entries()){
 const x=Math.round((i%3)*W/3),endX=Math.round((i%3+1)*W/3);
 // Lift rope attachments are drawn independently in engine. Crop the deck.
 const y=kind==='lift'?Math.round(H*.27):Math.round(Math.floor(i/3)*H/2),endY=Math.round((Math.floor(i/3)+1)*H/2);
 const crop=join(tmp,kind+'.png');
 mag(clean,'-crop',(endX-x)+'x'+(endY-y)+'+'+x+'+'+y,'+repage',crop);
 const b=mag(crop,'-alpha','extract','-format','%@','info:');
 if(!/^\d+x\d+\+\d+\+\d+$/.test(b))throw Error('Empty '+kind);
 mag(crop,'-crop',b,'+repage','-filter','point','-resize',w+'x'+h+'!','PNG32:'+join(out,kind+'.png'));
}
rmSync(tmp,{recursive:true,force:true});
