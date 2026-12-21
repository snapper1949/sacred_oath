// Technical 2x pixel-density environment atlas compilation.
import {execFileSync} from 'node:child_process';
import {mkdirSync} from 'node:fs';
import {dirname,join} from 'node:path';
import {fileURLToPath} from 'node:url';
const root=join(dirname(fileURLToPath(import.meta.url)),'..'),src=join(root,'source_art'),dst=join(root,'assets/hd/level');
mkdirSync(dst,{recursive:true});
const mag=(...a)=>execFileSync('magick',a);
mag(join(src,'level_far.png'),'-filter','point','-resize','1280x426!',join(dst,'far.png'));
mag(join(src,'level_mid.png'),'-channel','A','-threshold','75%','+channel','-fuzz','12%','-transparent','white','-filter','point','-resize','1500x500!','PNG32:'+join(dst,'mid.png'));
mag(join(src,'level_masonry.png'),'-crop','2172x550+0+174','+repage','-filter','point','-resize','288x72!',join(dst,'masonry.png'));
