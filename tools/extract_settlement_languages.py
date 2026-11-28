"""Extract only authored settlement lettering; crop transparent padding and correct mirrored export."""
import argparse, hashlib, io, json, shutil, zipfile
from pathlib import Path
import numpy as np
from PIL import Image, ImageOps
from psd_tools import PSDImage
from scipy import ndimage


def row_bands(image):
    rows=np.where(np.asarray(image.getchannel('A')).max(axis=1)>30)[0]
    groups=[]
    for y in rows:
        if not groups or y-groups[-1][-1]>35: groups.append([int(y)])
        else: groups[-1].append(int(y))
    return [(g[0],g[-1]+1) for g in groups]


def main():
    parser=argparse.ArgumentParser()
    parser.add_argument('archive',type=Path)
    parser.add_argument('repository',type=Path)
    args=parser.parse_args()
    source=args.repository/'art_sources/settlement_languages'
    source.mkdir(parents=True,exist_ok=True)
    if args.archive.resolve()!=(source/'source.zip').resolve():shutil.copyfile(args.archive,source/'source.zip')
    with zipfile.ZipFile(args.archive) as archive:
        psd_entry=next(item for item in archive.infolist() if item.filename.lower().endswith('.psd'))
        psd=PSDImage.open(io.BytesIO(archive.read(psd_entry)))
    layers=list(psd.descendants())
    # Explicit source layer indices were inspected, including the hidden ocean English and introductions.
    indices={'zh':[95,99,103,107], 'en':[96,100,104,108], 'ko':[97,101,105,109], 'es':[98,102,106,110]}
    introductions={'zh':91,'en':92,'ko':93,'es':94}
    output=args.repository/'正式地图工程/assets/art/heaven/settlement/localized'
    records={}
    for locale in indices:
        records[locale]={}
        for kind,index in list(zip(['hell','ocean','jungle','sky'],indices[locale]))+[('intro',introductions[locale]),('look',introductions[locale])]:
            layer=layers[index]
            image=layer.topil().convert('RGBA')
            bands=row_bands(image)
            if kind in ['intro','look']:
                y0,y1=(bands[0][0],bands[1][1]) if kind=='intro' else bands[2]
            elif locale=='zh':y0,y1=bands[-1]
            else:y0,y1=0,image.height
            crop=image.crop((0,y0,image.width,y1))
            box=crop.getchannel('A').getbbox()
            crop=ImageOps.mirror(crop.crop(box))
            target=output/locale/(kind+'.png')
            target.parent.mkdir(parents=True,exist_ok=True)
            crop.save(target)
            record={'file':str(target.relative_to(args.repository)).replace('\\','/'),'layer':index,'name':layer.name,'source_bbox':layer.bbox,'crop_y':[y0,y1],'trim_bbox':box,'flip_horizontal':True,'size':crop.size,'sha256':hashlib.sha256(target.read_bytes()).hexdigest()}
            if kind not in ['intro','look']:
                mask=np.asarray(crop.getchannel('A'))>80
                labels,count=ndimage.label(mask)
                candidates=[]
                for item in ndimage.find_objects(labels):
                    if item is None:continue
                    ys,xs=item
                    width,height=xs.stop-xs.start,ys.stop-ys.start
                    if width>45 and width>height*4:candidates.append([xs.start,ys.start,width,height])
                if not candidates:raise ValueError(f'Missing number underline: {locale}/{kind}')
                underline=max(candidates,key=lambda item:item[2])
                record['underline']=underline
                print(locale,kind,crop.size,'underline',underline)
            records[locale][kind]=record
    # Keep the already-approved number glyphs, without loading their 1920x5000 canvases.
    digit_rects=[(1241,4579,47,78),(389,4771,28,59),(535,4862,78,86),(554,4624,47,93),(877,4877,69,87),(1451,4889,52,80),(1134,4879,60,94),(740,4625,64,78),(994,4613,47,89),(1431,4616,64,98)]
    digit_records=[]
    for digit,(x,y,width,height) in enumerate(digit_rects):
        original=output.parent/(str(digit)+'.png')
        target=output/'digits'/(str(digit)+'.png')
        target.parent.mkdir(exist_ok=True)
        Image.open(original).crop((x,y,x+width,y+height)).save(target)
        digit_records.append({'source':str(original.relative_to(args.repository)).replace('\\','/'),'region':[x,y,width,height],'sha256':hashlib.sha256(target.read_bytes()).hexdigest()})
    (output/'layout.json').write_text(json.dumps(records,ensure_ascii=False,indent=2),encoding='utf-8')
    (source/'provenance.json').write_text(json.dumps({'archive_sha256':hashlib.sha256(args.archive.read_bytes()).hexdigest(),'art':records,'digits':digit_records},ensure_ascii=False,indent=2),encoding='utf-8')

if __name__=='__main__':main()
