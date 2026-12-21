/* Technical sprite atlas packing. Run: node scripts/pack_sprites.mjs /path/to/source-images */
import {execFileSync} from 'node:child_process';
import {mkdirSync,readdirSync,writeFileSync,mkdtempSync,rmSync} from 'node:fs';
import {join,dirname} from 'node:path';
import {tmpdir} from 'node:os';
import {fileURLToPath} from 'node:url';
const here=dirname(fileURLToPath(import.meta.url)), D=process.argv.includes('--hd')?2:1, out=join(here,D===2?'../assets/hd/sprites':'../assets/sprites');
const input=process.argv[2]; if(!input) throw Error('Provide original sprite source image directory');
mkdirSync(out,{recursive:true}); const tmp=mkdtempSync(join(tmpdir(),'sacred-oath-'));
const mag=(...args)=>execFileSync('magick',args,{encoding:'utf8'}).trim();
const identify=(p)=>mag('identify','-format','%w %h',p).split(' ').map(Number);
const plans=[
 ['idle','cf374bfb',3,2,0,6,6,[0,5],true],
 ['run','4ecc2ce3',4,2,0,8,12,[0,4],true],
 ['jump','18a0ffdf',3,2,0,6,12,[1,2],false],
 ['air_attack','83a99d79',4,2,0,8,20,[0,6],false],
 ['light1','e7657259',4,2,0,8,20,[0,7],false],
 ['light2','6d179ef1',6,2,0,6,20,[0,1],false],
 ['light3','6d179ef1',6,2,6,6,17.142857,[10,11],false],
 ['heavy','f2ce6e59',4,2,0,8,10.666667,[0,7],false],
 ['block','75618fd1',6,2,0,6,18,[0,1],false],
 ['parry','75618fd1',6,2,6,6,20,[6,11],false],
 ['counter','b5d986f0',6,2,0,6,20,[1,5],false],
 ['guard_break','b5d986f0',6,2,6,6,8,[6,11],false],
 ['hurt','cc26f7b8',4,3,0,4,16,[1,3],false],
 ['death','cc26f7b8',4,3,4,8,12,[4,5],false]
];
const manifest={cell:[96*D,80*D],origin:[48*D,68*D],density:D,animations:{}};
for(const [name,prefix,cols,rows,start,count,fps,refs,loop] of plans){
 const source=join(input,readdirSync(input).find(f=>f.startsWith('exec-'+prefix)&&f.endsWith('.png')));
 const [w,h]=identify(source);
 // Adapt grid split to nearby empty alpha columns so long blades are not split.
 const mask=execFileSync('magick',[source,'-alpha','extract','-threshold','50%','-depth','8','gray:-'],{maxBuffer:20*1024*1024});
 const cuts=(length,n,score)=>{
  const result=[0];
  for(let i=1;i<n;i++){
   const ideal=Math.round(length*i/n), radius=Math.round(length/n*.19);
   let best=ideal, bestScore=Infinity;
   for(let k=ideal-radius;k<=ideal+radius;k++){
    const v=score(k)*10000+Math.abs(k-ideal);
    if(v<bestScore){bestScore=v;best=k;}
   }
   result.push(best);
  }
  result.push(length);return result;
 };
 const ys=cuts(h,rows,k=>{let n=0; for(let x=0;x<w;x++) if(mask[k*w+x]) n++;return n;});
 const xs=Array.from({length:rows},(_,r)=>cuts(w,cols,k=>{let n=0;for(let y=ys[r];y<ys[r+1];y++)if(mask[y*w+k])n++;return n;}));
 const get=(idx)=>{
  const r=Math.floor(idx/cols), c=idx%cols;
  const x=xs[r][c],y=ys[r],cw=xs[r][c+1]-x,ch=ys[r+1]-y;
  const anchor=(c+.53)*w/cols-x;
  const crop=join(tmp,name+'-'+idx+'.png');
  mag(source,'-crop',cw+'x'+ch+'+'+x+'+'+y,'+repage','-channel','A','-threshold','50%','+channel',crop);
  const box=mag(crop,'-alpha','extract','-format','%@','info:').match(/(\d+)x(\d+)\+(\d+)\+(\d+)/);
  if(!box)throw Error('Invalid bounding box '+name+idx);
  return {crop,cw,ch,anchor,bw:+box[1],bh:+box[2],bx:+box[3],by:+box[4]};
 };
 const ref=refs.map(get);
 const height=ref.reduce((a,b)=>a+b.bh,0)/ref.length;
 const scale=48/height, images=[];
 for(let i=0;i<count;i++){
  const f=get(start+i), bounded=join(tmp,name+'-body'+i+'.png'), cell=join(tmp,name+'-cell'+i+'.png');
  const nw=Math.max(1,Math.round(f.bw*scale)), nh=Math.max(1,Math.round(f.bh*scale));
  // Cell coordinates align the torso instead of bounding-box centers (cape and sword change extent).
  const anchor=f.anchor;
  let dx=Math.round(48+(f.bx-anchor)*scale), dy=68-nh;
  if(name==='run'&&(i===3||i===7))dy-=3;
  if(name==='jump'&&(i===2||i===3))dy-=2;
  if(nw>96||nh>68||dx<0||dx+nw>96) {
   dx=Math.max(0,Math.min(96-nw,dx)); dy=Math.max(0,dy);
   if(nw>96||nh>80)throw Error('Sprite would clip: '+name+i);
  }
  mag(f.crop,'-crop',f.bw+'x'+f.bh+'+'+f.bx+'+'+f.by,'+repage','-filter','point','-resize',(nw*D)+'x'+(nh*D)+'!',bounded);
  mag('-size',(96*D)+'x'+(80*D),'xc:none',bounded,'-geometry','+'+(dx*D)+'+'+(dy*D),'-composite','PNG32:'+cell);
  images.push(cell);
 }
 mag(...images,'+append','PNG32:'+join(out,name+'.png'));
 manifest.animations[name]={file:name+'.png',count,fps,loop};
 console.log(name,count,scale.toFixed(3));
}
writeFileSync(join(out,'manifest.json'),JSON.stringify(manifest,null,2)+'\n');
rmSync(tmp,{recursive:true,force:true});
// Rebuild the stable idle loop after packing the original source art.
execFileSync(process.execPath,[join(here,'refine_idle.mjs'),'--capture-base',...(D===2?['--hd']:[])],{stdio:'inherit'});
