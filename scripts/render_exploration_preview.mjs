// Offline demonstration using actual packed game textures, not a game capture.
import {execFileSync} from 'node:child_process';
import {mkdtempSync,rmSync} from 'node:fs';
import {tmpdir} from 'node:os';
import {dirname,join} from 'node:path';
import {fileURLToPath} from 'node:url';
const root=join(dirname(fileURLToPath(import.meta.url)),'..'),a=join(root,'assets/hd'),e=join(a,'exploration');
const tmp=mkdtempSync(join(tmpdir(),'sacred-explore-preview-')),out=process.argv[2];if(!out)throw Error('Output GIF path required');
const mag=(...args)=>execFileSync('magick',args);
const bg=join(tmp,'base.png'),tile=join(tmp,'tile.png'),floor=join(tmp,'floor.png'),lower=join(tmp,'lower.png'),mid=join(tmp,'mid.png'),ledge=join(tmp,'ledge.png');
mag(join(a,'level/mid.png'),'-modulate','72,77,100',mid);
mag(join(a,'level/masonry.png'),'-modulate','84,86,100',tile);
mag(tile,'-crop','288x72+0+0','+repage','+append',floor);
mag(tile,'-crop','124x18+0+0','+repage',lower);
mag(join(e,'ledge.png'),'-filter','point','-resize','140x16!',ledge);
mag(join(a,'level/far.png'),'-crop','640x360+0+48','+repage',mid,'-geometry','+0-156','-composite',floor,'-geometry','+0+288','-composite',floor,'-geometry','+288+288','-composite',floor,'-geometry','+576+288','-composite',lower,'-geometry','+246+228','-composite',ledge,'-geometry','+262+152','-composite',bg);
const frames=[];
for(let i=0;i<38;i++){
 const t=i*.085;
 let x=280,y=228,clip='idle',frame=Math.floor(t*8)%12;
 if(t>=.25&&t<.89){
  let u=(t-.25)/.64; x=280+5*u;y=228-76*u-68*4*u*(1-u);clip='jump';frame=u<.25?1:u<.45?2:u<.65?3:4;
 }else if(t>=.89){x=285;y=152;
  if(t>=1.02&&t<1.79){clip='heavy';frame=Math.min(7,Math.floor((t-1.02)/.77*8));x+=Math.min(10,(t-1.02)*16);}
  else if(t>=1.79&&t<2.21){x=295+(t-1.79)/.42*37;clip='run';frame=Math.floor((t-1.79)*12)%8;}
  else if(t>=2.21){x=332;clip='idle';frame=Math.floor(t*8)%12; if(t>=2.62&&t<2.99){x=332+58*(t-2.62)/.37;clip='run';frame=Math.floor((t-2.62)*12)%8;}else if(t>=2.99){x=390;}}
 }
 const hero=join(tmp,'hero.png');mag(join(a,'sprites/'+clip+'.png'),'-crop','192x160+'+(frame*192)+'+0','+repage',hero);
 const args=[bg,join(e,t<1.37?'sealed.png':'recess.png'),'-geometry','+290+74','-composite'];
 if(t>=1.37){
  args.push(join(e,t>=2.21?'open.png':'closed.png'),'-geometry',t>=2.21?'+310+114':'+310+120','-composite');
  if(t<1.77){let age=t-1.37;for(let j=0;j<12;j++){let px=310+j%4*10+age*(20+j*7),py=85+j%3*14-age*50+220*age*age;args.push('-fill','#ba8c5e','-draw','rectangle '+Math.round(px)+','+Math.round(py)+' '+Math.round(px+4)+','+Math.round(py+4));}}
  if(t>=2.21&&t<2.58){args.push(join(e,'cross.png'),'-geometry','+322+'+Math.round(93-(t-2.21)*22),'-composite');}
 }
 args.push(hero,'-geometry','+'+Math.round(x-96)+'+'+Math.round(y-136),'-composite');
 args.push('-fill','#211c22','-draw','roundrectangle 368,8 630,61 2,2','-fill','#e1c597','-font','DejaVu-Sans','-pointsize','15','-annotate','+380+28','OUTER RAMPARTS','-fill','#cfb77c','-pointsize','14','-annotate','+380+49',t>=2.58?'FOES 0/9     RELICS 1/3':'FOES 0/9     RELICS 0/3');
 if(t>=1.37){args.push('-fill','#f4dbad','-stroke','#241b23','-strokewidth','1','-pointsize','16','-annotate','+12+82',t>=2.58?"Pilgrim's Cross recovered":'Hidden chamber discovered');}
 const dest=join(tmp,'f'+i+'.png');mag(...args,dest);frames.push(dest);
}
mag('-loop','0',...frames.flatMap((f,i)=>['-delay',i===frames.length-1?'45':'8',f]),'-layers','Optimize',out);
rmSync(tmp,{recursive:true,force:true});
