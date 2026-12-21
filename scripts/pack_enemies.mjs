/* Technical sprite atlas compilation; source art remains untouched. */
import {execFileSync} from 'node:child_process';
import {mkdirSync,mkdtempSync,rmSync} from 'node:fs';
import {join,dirname} from 'node:path';
import {tmpdir} from 'node:os';
import {fileURLToPath} from 'node:url';
const root=join(dirname(fileURLToPath(import.meta.url)),'..'), D=process.argv.includes('--hd')?2:1, out=join(root,D===2?'assets/hd/enemies':'assets/enemies');
mkdirSync(out,{recursive:true}); const tmp=mkdtempSync(join(tmpdir(),'sacred-oath-enemies-'));
const mag=(...a)=>execFileSync('magick',a,{encoding:'utf8'}).trim();
for(const kind of (process.argv.includes('--commander-only')?['commander']:['swordsman','shield','archer','commander'])){
 const src=join(root,'source_art','enemy_'+kind+'.png'), clean=join(tmp,kind+'.png');
 const threshold=kind==='swordsman'?'80%':'50%';
 mag(src,'-channel','A','-threshold',threshold,'+channel','PNG32:'+clean);
 const [w,h]=mag('identify','-format','%w %h',clean).split(' ').map(Number);
 const mask=execFileSync('magick',[clean,'-alpha','extract','-depth','8','gray:-'],{maxBuffer:10*1024*1024});
 const cuts=(len,score)=>{
  let result=[0];
  for(let i=1;i<4;i++){
   let ideal=Math.round(len*i/4), best=ideal, bestScore=Infinity;
   for(let k=ideal-Math.round(len/4*.18);k<=ideal+Math.round(len/4*.18);k++){
    let v=score(k)*10000+Math.abs(k-ideal);
    if(v<bestScore){bestScore=v;best=k;}
   }
   result.push(best);
  }
  return [...result,len];
 };
 const ys=cuts(h,k=>{let n=0;for(let x=0;x<w;x++)if(mask[k*w+x])n++;return n;});
 const xs=Array.from({length:4},(_,r)=>cuts(w,k=>{let n=0;for(let y=ys[r];y<ys[r+1];y++)if(mask[y*w+k])n++;return n;}));
 const get=(r,c)=>{
  const x=xs[r][c],y=ys[r],cw=xs[r][c+1]-x,ch=ys[r+1]-y;
  const crop=join(tmp,kind+r+c+'.png');
  mag(clean,'-crop',cw+'x'+ch+'+'+x+'+'+y,'+repage',crop);
  const b=mag(crop,'-alpha','extract','-format','%@','info:').match(/(\d+)x(\d+)\+(\d+)\+(\d+)/);
  if(!b)throw Error('empty '+kind+r+c);
  return {crop,bw:+b[1],bh:+b[2],bx:+b[3],by:+b[4],anchor:(c+.5)*w/4-x};
 };
 const base=[0,1,2,3].map(c=>get(0,c));
 const scale=(kind==='commander'?54:(kind==='shield'?46:44))/(base.reduce((sum,f)=>sum+f.bh,0)/4);
 for(const [r,clip] of ['idle','walk','attack','hurt'].entries()){
  const frames=[];
  for(let c=0;c<4;c++){
   // Stable enemy idle: same grounded pose; no inconsistent generated equipment.
   const f=get(r,r===0?0:c), cell=join(tmp,kind+clip+c+'cell.png');
   const nw=Math.max(1,Math.round(f.bw*scale)),nh=Math.max(1,Math.round(f.bh*scale));
   const dx=Math.max(0,Math.min(96-nw,Math.round(48+(f.bx-f.anchor)*scale)));
   const bounded=join(tmp,kind+clip+c+'body.png');
   if(nw>96||nh>68)throw Error('Frame exceeds cell '+kind+clip+c);
   mag(f.crop,'-crop',f.bw+'x'+f.bh+'+'+f.bx+'+'+f.by,'+repage','-filter','point','-resize',(nw*D)+'x'+(nh*D)+'!',bounded);
   mag('-size',(96*D)+'x'+(80*D),'xc:none',bounded,'-geometry','+'+(dx*D)+'+'+((68-nh)*D),'-composite','PNG32:'+cell);
   frames.push(cell);
  }
  mag(...frames,'+append','PNG32:'+join(out,kind+'_'+clip+'.png'));
 }
 console.log(kind,ys,xs,scale);
}
rmSync(tmp,{recursive:true,force:true});

// Rebuild grounded idle atlases from the new base.
execFileSync(process.execPath,[join(root,"scripts/refine_enemy_idle.mjs"),"--capture-base",...(D===2?["--hd"]:[]),...(process.argv.includes('--commander-only')?['--commander-only']:[])],{stdio:"inherit"});
