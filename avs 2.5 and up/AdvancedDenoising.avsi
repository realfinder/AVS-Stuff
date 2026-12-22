# Advanced Denoising v1.921
# Collections of Functions

### Functions list:-
# MotionThresh
# MotionRamp
# admfilter
# edgesidebleed
# chromaedgesidebleed
# chromasidebleed
# chromasidebleed2
# sComb
# scombmask
# filtering_wsb
# filtering_wbb
# filtering_wob
# sypixsub
# LUTComb
# sGConvolution
# AnimeMask3
# AnimeMask4
# SRFEdgeMask
# SRFEdgeMask2
# bleedingAnalogChromaFixer

####################################################

# MotionThresh by mf, mod by A.SONY
# Simple scenechange-proof motion threshold
# Tile outputs 16x16 clip for speed
# Use tile=true for conditional filtering, tile=false for masking
 
function MotionThresh(clip motinc, float thresh, bool "tile", bool "fast", int "cache") {
fast = Default(fast, false)
tile = Default(tile,  fast)
cache= default(cache,10)

sisphbd = AvsPlusVersionNumber > 2294
 
sislumaonly = !(VersionNumber() < 2.60) ? sisphbd ? motinc.isy() : motinc.isy8() : nop()

motinc = fast && !sislumaonly ? sisphbd ? motinc.converttoy() : motinc.converttoy8() : motinc
black  = !fast ? BlankClip(motinc, width=16, height=16               ) : BlankClip(motinc, width=16, height=16, Color_yuv=color_black)
white  = !fast ? BlankClip(motinc, width=16, height=16, color=$FFFFFF) : BlankClip(motinc, width=16, height=16, Color_yuv=color_white)
cond1  = fast ? nop() : ConditionalFilter(motinc, white, black, "YDifferenceFromPrevious()", "greaterthan", String(thresh))
cond2  = fast ? nop() : ConditionalFilter(motinc, white, black, "YDifferenceToNext()", "greaterthan", String(thresh))
fast ? eval("""
global MotionThreshblack = black
global MotionThreshthresh = thresh
global MotionThreshmotinc = motinc
global mtcav=0
global mtnav=0
global sisphbdr = sisphbd
""") : nop()
fast ? white.ScriptClip("""
MotionThreshwhite = last
motinc = MotionThreshmotinc
cfr=current_frame
 
mtpav=cfr<3 ? 0 : mtcav
global mtcav=cfr<2 ? 0 : mtnav
mtnavb = sisphbdr ? BitsPerComponent() > 8 ? BitsPerComponent() == 10 ? 4 : BitsPerComponent() == 12 ? 8 : BitsPerComponent() == 14 ? 64 : 256 : nop() : nop()
global mtnav=sisphbdr ? isvideofloat() ? morinc.YDifferenceToNext()*255.0 : BitsPerComponent() > 8 ? BitsPerComponent() < 16 ? morinc.YDifferenceToNext()/mtnavb : morinc.YDifferenceToNext()/256 : morinc.YDifferenceToNext() : morinc.YDifferenceToNext()
global mtnav=sisphbdr ? isvideofloat() ? motinc.trim(1,0).AverageLuma()*255.0 : BitsPerComponent() > 8 ? motinc.trim(1,0).AverageLuma()/mtnavb : motinc.trim(1,0).AverageLuma() : motinc.trim(1,0).AverageLuma()

cond1 = abs(mtcav-mtpav) > MotionThreshthresh ? MotionThreshwhite : MotionThreshblack
cond2 = abs(mtcav-mtnav) > MotionThreshthresh ? MotionThreshwhite : MotionThreshblack
Overlay(cond1, cond2, mode="darken")
""") : nop()
resmt = sh_GetUserGlobalIMTint(true)
fast ? last : Overlay(cond1, cond2, mode="darken")
tile ? last : resmt!=1 ? Eval("try { PointResizemt(motinc.width, motinc.height,threads=resmt) } catch(error_msg) { PointResize(motinc.width, motinc.height) }") : PointResize(motinc.width, motinc.height)
fast ? cache<0 ? last : last.RequestLinear(8, cache, 5, false, false) : last
}


######################################################################
# MotionRamp by mf, mod for speed by A.SONY
# Average motion soft-thresholding based on 5 thresholds
# Dependancies: MotionThresh, ParameterisedBlend or Average if avs is 2.6 or up
 
function MotionRamp(clip morinc, float thresh1, float thresh2, float thresh3, float thresh4, float thresh5, int "min", int "max", int "floor", int "ceil", int "radius", bool "tile", bool "fast", int "cache") {
min = Default(min, 0)
max = Default(max, 255)
floor = Default(floor, 0)
ceil  = Default(ceil, 255)
radius = Default(radius, 2)
fast = Default(fast, false)
tile = Default(tile,  fast)
cache= default(cache,10)

sisphbd = AvsPlusVersionNumber > 2294

morinc = morinc.killaudio()
 
sislumaonly = fast ? sisphbd ? morinc.isy() : morinc.isy8() : false

sisavs26 = !(VersionNumber() < 2.60)

sfas = fast && sisavs26
 
sfas && !sislumaonly ? sisphbd ? morinc.converttoy() : morinc.converttoy8() : morinc

fast ? eval("""
white = BlankClip(last, width=sfas ? 1 : 16, height=sfas ? 1 : 16, Color_yuv=color_white)
global MotionThreshblack = BlankClip(last, width=sfas ? 1 : 16, height=sfas ? 1 : 16, Color_yuv=color_black)
global MotionThreshthresh1 = thresh1
global MotionThreshthresh2 = thresh2
global MotionThreshthresh3 = thresh3
global MotionThreshthresh4 = thresh4
global MotionThreshthresh5 = thresh5
global MotionThreshmorinc = last
global mtnav=0
global sisavs26r = sisavs26
global sisphbdr = sisphbd
""") : last
fast ? white.ScriptClip("""
morinc = MotionThreshmorinc
MotionThreshwhite = last
cfr=current_frame
 
mtpav=cfr<1 ? 0 : mtnav
mtnavb = sisphbdr ? BitsPerComponent() > 8 ? BitsPerComponent() == 10 ? 4 : BitsPerComponent() == 12 ? 8 : BitsPerComponent() == 14 ? 64 : nop() : nop() : nop()
global mtnav=sisphbdr ? isvideofloat() ? morinc.YDifferenceToNext()*255.0 : BitsPerComponent() > 8 ? BitsPerComponent() < 16 ? morinc.YDifferenceToNext()/mtnavb : morinc.YDifferenceToNext()/256 : morinc.YDifferenceToNext() : morinc.YDifferenceToNext()

cond11 = mtpav > MotionThreshthresh1 ? MotionThreshwhite : MotionThreshblack
cond21 = mtnav > MotionThreshthresh1 ? MotionThreshwhite : MotionThreshblack
c1=Overlay(cond11, cond21, mode="darken")

cond12 = mtpav > MotionThreshthresh2 ? MotionThreshwhite : MotionThreshblack
cond22 = mtnav > MotionThreshthresh2 ? MotionThreshwhite : MotionThreshblack
c2=Overlay(cond12, cond22, mode="darken")

cond13 = mtpav > MotionThreshthresh3 ? MotionThreshwhite : MotionThreshblack
cond23 = mtnav > MotionThreshthresh3 ? MotionThreshwhite : MotionThreshblack
c3=Overlay(cond13, cond23, mode="darken")

cond14 = mtpav > MotionThreshthresh4 ? MotionThreshwhite : MotionThreshblack
cond24 = mtnav > MotionThreshthresh4 ? MotionThreshwhite : MotionThreshblack
c4=Overlay(cond14, cond24, mode="darken")

cond15 = mtpav > MotionThreshthresh5 ? MotionThreshwhite : MotionThreshblack
cond25 = mtnav > MotionThreshthresh5 ? MotionThreshwhite : MotionThreshblack
c5=Overlay(cond15, cond25, mode="darken")

!sisavs26r ? Interleave(c3, c2, c4, c1, c5).ParameterisedBlend(0.20, 0.20, 0.20, 0.20, 0.20, gamma=1, scaleweights=false).SelectEvery(5,0) : Average(c3, 0.20, c2, 0.20, c4, 0.20, c1, 0.20, c5, 0.20)
""") : !sisavs26 ? Interleave(MotionThresh(thresh3, tile=true), MotionThresh(thresh2, tile=true), MotionThresh(thresh4, tile=true), MotionThresh(thresh1, tile=true), MotionThresh(thresh5, tile=true)).ParameterisedBlend(0.20, 0.20, 0.20, 0.20, 0.20, gamma=1, scaleweights=false).SelectEvery(5,0) : \
                   Average(MotionThresh(thresh3, tile=true), 0.20, MotionThresh(thresh2, tile=true), 0.20, MotionThresh(thresh4, tile=true), 0.20, MotionThresh(thresh1, tile=true), 0.20, MotionThresh(thresh5, tile=true), 0.20)
fast ? cache<0 ? last : last.RequestLinear(8, cache, 5, false, false) : last
TemporalSoften(radius,255,0,255,2)
fast ? last : Levels(floor, 1, ceil, min, max)
fast ? last : ColorYUV(levels="TV->PC")
resmt = sh_GetUserGlobalIMTint(true)
tile ? last : resmt!=1 ? Eval("try { PointResizemt(morinc.width, morinc.height,threads=resmt) } catch(error_msg) { PointResize(morinc.width, morinc.height) }") : PointResize(morinc.width, morinc.height)
}


##########
function admfilter(clip oin, bool "mc", float "f", bool "DarkPreserve", float "rStr", float "amp", bool "lsb", bool "lsb_in", bool "lsb_out", bool "luma_rebuild", bool "u", bool "v", string "pp", string "dfttest_params", string "mcdfttest_params", string "custom_filter", clip "MotionRampadc", bool "mcf", clip "ppsuper", clip "super", clip "exmcclip", bool "nlsb", bool "bthr") {
iscf = defined(custom_filter)
bthr = default (bthr      , true)
d = default (DarkPreserve      , true)
exmc = defined(exmcclip)
mc = default (mc      , !iscf)
sisphbd = AvsPlusVersionNumber > 2294
f = Default(f, 16.0)
sischbd = sisphbd ? oin.BitsPerComponent() > 8 : false
lsb = default (lsb, iscf ? false : sischbd ? false : true)
nlsb = default (nlsb, sisphbd && lsb)
lsb_in = default (lsb_in      , false)
u = default (u      , true)
v = default (v      , true)
mcf = default (mcf, sischbd || exmc || (nlsb && lsb_in))
oin8 = lsb_in ? oin.ditherpost(mode=7,slice=false,u=u ? 3 : 1,v=v ? 3 : 1) : oin
    ox = oin8.width()
    oy = oin8.height()
    HD = (ox > 1099 || oy > 599)
lsb_out = default (lsb_out      , lsb_in)
lsb = lsb_in || lsb_out ? true : lsb
luma_rebuild = default (luma_rebuild      , !iscf)
dfttest_params = default(dfttest_params, "")
mcdfttest_params = default(mcdfttest_params, "")
pp = default (pp, "oin8.blur(1.53)")

pel = HD ? 1 : 2

super = defined(super) ? super : mcf ? oin8.MSuper(pel=pel, levels=1, chroma=(U || V)) : nop()
ppsu = defined(ppsuper) ? ppsuper :  mcf ? oin.spp_super(pp=Eval(pp),rStr=rStr,amp=amp,lsb_in=lsb_in,lsb=lsb,luma_rebuild=luma_rebuild,u=u,v=v,hd=hd) : nop()
exmcclip = mcf ? exmc ? exmcclip : nlsb && lsb_in ? oin.ConvertFromStacked().sMCclips(ppsu,super.convertbits(16),hd=hd).ConvertToStacked() : oin8.sMCclips(ppsu,super,hd=hd) : exmcclip

custom_filter = defined(custom_filter) ? custom_filter : \
							mcf ? "dfttestmc(pp=oin8,lsb=lsb, Sigma=bthr ? (min(bthrvs,adSigma)+1.0)/f : (adSigma+1.0)/f,lsb_in=lsb_in,u=u,v=v,slices=false,super=super,input8=oin8,hd=hd,exmcclip=exmcclip,dfttest_params=dfttest_params" + mcdfttest_params + ")" : \
                                                         mc ? "dfttestmc(pp=Eval(pp),lsb=lsb, Sigma=bthr ? (min(bthrvs,adSigma)+1.0)/f : (adSigma+1.0)/f,rStr=rStr,amp=amp,lsb_in=lsb_in,luma_rebuild=luma_rebuild,u=u,v=v,dfttest_params=dfttest_params" + mcdfttest_params + ")" : \
                                                              "dfttest(lsb=lsb, Sigma=bthr ? (min(bthrvs,adSigma)+1.0)/f : (adSigma+1.0)/f, lsb_in=lsb_in,u=u,v=v" + dfttest_params + ")"

oin
MotionRampadc = defined(MotionRampadc) ? MotionRampadc : oin8.MotionRamp(5.0,10.0,15.0,20.0,25.0,Max=255,fast=True)
lsb_out && !lsb_in ? Dither_convert_8_to_16() : lsb_in && !lsb_out ? Ditherpost(mode=-1, y=1, u=1,v=1) : last
return GScriptClip("""
                     bthrv   = bthr ? AverageLuma() : nop()
                     adfloat = AverageLuma(MotionRampadc)
                     adSigmb = sisphbd ? BitsPerComponent() > 8 ? BitsPerComponent() == 10 ? 4 : BitsPerComponent() == 12 ? 8 : BitsPerComponent() == 14 ? 64 : nop() : nop() : nop()
                     adSigma = sisphbd ? isvideofloat() ? adfloat*255.0 : BitsPerComponent() > 8 ? BitsPerComponent() < 16 ? adfloat/adSigmb : adfloat/256 : adfloat : adfloat
					 bthrvs  = bthr ? sisphbd ? isvideofloat() ? bthrv*255.0 : BitsPerComponent() > 8 ? BitsPerComponent() < 16 ? bthrv/adSigmb : bthrv/256 : bthrv : bthrv : nop()
                     (lsb_out && !lsb_in) || (lsb_in && !lsb_out) ? oin : last
                     adden = Eval(custom_filter)
                     d ? DarkPreserve_function(filtered=nlsb && lsb ? adden.ConvertFromStacked() : adden, original=nlsb && lsb_in ? last.ConvertFromStacked() : nlsb && lsb ? last.Convertbits(16) : last, u=u ? 3 : 4, v=v ? 3 : 4, lsb=lsb && !nlsb, lsb_in=lsb_in && !nlsb, lsb_out=lsb_out && !nlsb) : adden
                     d && lsb && nlsb ? ConvertToStacked() : last
                     d && lsb && nlsb && !lsb_out ? Ditherpost(mode=7, slice=false) : last
                     !d && !lsb_out && lsb ? Ditherpost(mode=7, slice=false) : last
                     """, args="MotionRampadc, f, d, rStr, amp, lsb_in, lsb_out, lsb, luma_rebuild, u, v,dfttest_params,mcdfttest_params,pp,oin,custom_filter,sisphbd,super,oin8,hd,exmcclip,nlsb,bthr")
}


##########
#edge side bleed v 2.3
#original idea by "colours", this function mod by A.SONY
##########
function edgesidebleed(clip input, float "w32", float "w16", float "w8", float "w4", float "w2", bool "bleed", bool "chroma", int "mode", float "w1", float "w3") {
w2     = Default(w2,     0.001)
w4     = Default(w4,     0.055)
w8     = Default(w8,     0.015)
w16    = Default(w16,     0.02)
w32    = Default(w32,    0.001)
w1     = Default(w1,      0.00)
w3     = Default(w3,      0.00)
chroma = default(chroma, false)
mode   = default(mode,       0)
avs26  = !(VersionNumber() < 2.6)
bleed  = default(bleed, avs26)

sisyuy2 = input.isyuy2()
input = sisyuy2 && avs26 ? input.converttoyv16() : input

sisphbd = !chroma ? AvsPlusVersionNumber > 2294 : nop()
sislumaonly = !chroma ? sisphbd ? input.isy() : !avs26 ? true : input.isy8() : nop()
!chroma ? sislumaonly ? input : sisphbd ? input.converttoy() : input.converttoy8() : input
w = bleed ?  Width() : nop()
h = bleed ? Height() : nop()

shift32 = w32!=0 ? !bleed ? Crop(Width()-32,0,32,0,true).StackHorizontal(Crop(0,0,-32,0,true)) : nop() : nop()
shift32 = w32!=0 ? bleed ? BicubicResize (w / 32, h, 1, 0,src_left=-32).BicubicResize (w, h, 1, 0) : shift32 : nop()
w32==0 ? last : mode == 0 ? average(last,1+w32,shift32,-w32) : mode==1 ? lightPreserve_function(average(last,1+w32,shift32,-w32),last) : DarkPreserve_function(average(last,1+w32,shift32,-w32),last)
shift16 = w16!=0 ? !bleed ? Crop(Width()-16,0,16,0,true).StackHorizontal(Crop(0,0,-16,0,true)) : nop() : nop()
shift16 = w16!=0 ? bleed ? BicubicResize (w / 16, h, 1, 0,src_left=-16).BicubicResize (w, h, 1, 0) : shift16 : nop()
w16==0 ? last : mode == 0 ? average(last,1+w16,shift16,-w16) : mode==1 ? lightPreserve_function(average(last,1+w16,shift16,-w16),last) : DarkPreserve_function(average(last,1+w16,shift16,-w16),last)
shift8 = w8!=0 ? !bleed ? Crop(Width()-8,0,8,0,true).StackHorizontal(Crop(0,0,-8,0,true)) : nop() : nop()
shift8 = w8!=0 ? bleed ? BicubicResize (w / 8, h, 1, 0,src_left=-8).BicubicResize (w, h, 1, 0) : shift8 : nop()
w8==0 ? last : mode == 0 ? average(last,1+w8,shift8,-w8) : mode==1 ? lightPreserve_function(average(last,1+w8,shift8,-w8),last) : DarkPreserve_function(average(last,1+w8,shift8,-w8),last)
shift4 = w4!=0 ? !bleed ? Crop(Width()-4,0,4,0,true).StackHorizontal(Crop(0,0,-4,0,true)) : nop() : nop()
shift4 = w4!=0 ? bleed ? BicubicResize (w / 4, h, 1, 0,src_left=-4).BicubicResize (w, h, 1, 0) : shift4 : nop()
w4==0 ? last : mode == 0 ? average(last,1+w4,shift4,-w4) : mode==1 ? lightPreserve_function(average(last,1+w4,shift4,-w4),last) : DarkPreserve_function(average(last,1+w4,shift4,-w4),last)
shift3 = w3!=0 ? !bleed ? Crop(Width()-3,0,3,0,true).StackHorizontal(Crop(0,0,-3,0,true)) : nop() : nop()
shift3 = w3!=0 ? bleed ? BicubicResize (w / 3, h, 1, 0,src_left=-1).BicubicResize (w, h, 1, 0) : shift3 : nop()
w3==0 ? last : mode == 0 ? average(last,1+w3,shift3,-w3) : mode==1 ? lightPreserve_function(average(last,1+w3,shift3,-w3),last) : DarkPreserve_function(average(last,1+w3,shift3,-w3),last)
shift2 = w2!=0 ? !bleed ? Crop(Width()-2,0,2,0,true).StackHorizontal(Crop(0,0,-2,0,true)) : nop() : nop()
shift2 = w2!=0 ? bleed ? BicubicResize (w / 2, h, 1, 0,src_left=-2).BicubicResize (w, h, 1, 0) : shift2 : nop()
w2==0 ? last : mode == 0 ? average(last,1+w2,shift2,-w2) : mode==1 ? lightPreserve_function(average(last,1+w2,shift2,-w2),last) : DarkPreserve_function(average(last,1+w2,shift2,-w2),last)
shift1 = w1!=0 ? !bleed ? Crop(Width()-1,0,1,0,true).StackHorizontal(Crop(0,0,-1,0,true)) : nop() : nop()
shift1 = w1!=0 ? bleed ? BicubicResize (w / 2, h, 1, 0,src_left=-1).BicubicResize (w, h, 1, 0) : shift1 : nop()
w1==0 ? last : mode == 0 ? average(last,1+w1,shift1,-w1) : mode==1 ? lightPreserve_function(average(last,1+w1,shift1,-w1),last) : DarkPreserve_function(average(last,1+w1,shift1,-w1),last)

!chroma ? sislumaonly ? last : sisphbd ? CombinePlanes(last,input,planes="YUV",sample_clip=input) : ytouv(input.utoy8(),input.vtoy8(),last) : last
sisyuy2 ? converttoyuy2() : last
}


##########
#chroma edge sidebleed v 1.0
#same as edgesidebleed but for chroma
##########
function chromaedgesidebleed(clip input, bool "fright", float "w32", float "w16", float "w8", float "w4", float "w2", bool "bleed", int "mode", float "w1", float "w3") {
fright  = default(fright, true)
w2     = Default(w2,     0.05)
w4     = Default(w4,     0.05)
w8     = Default(w8,     0.05)
w16    = Default(w16,     0.05)
w32    = Default(w32,    0.05)
w1     = Default(w1,      0.05)
w3     = Default(w3,      0.05)
mode   = default(mode,       0)
avs26  = !(VersionNumber() < 2.6)
bleed  = default(bleed, avs26)


input = fright ? input.FlipHorizontal() : input

sisyuy2 = input.isyuy2()
input = sisyuy2 && avs26 ? input.converttoyv16() : input

sisphbd = AvsPlusVersionNumber > 2294
sislumaonly = sisphbd ? input.isy() : !avs26 ? false : input.isy8()
Assert(!sislumaonly, "why you use this on no chroma clip?!")

y=!avs26 ? input : sisphbd ? input.converttoy() : input.converttoy8()
u=!avs26 ? input.utoy() : sisphbd ? input.ExtractU() : input.utoy8()
v=!avs26 ? input.vtoy() : sisphbd ? input.ExtractV() : input.vtoy8()

u=u.edgesidebleed(w32, w16, w8, w4, w2, bleed, false, mode, w1, w3)
v=v.edgesidebleed(w32, w16, w8, w4, w2, bleed, false, mode, w1, w3)
YToUV(u,v,y)
sisyuy2 ? converttoyuy2() : last
fright ? FlipHorizontal() : last
}


##########
#chroma edge side bleed (aka pink artifacts) fix, by A.SONY
##########
function chromasidebleed(clip input, int "diameter", float "sDev", float "iDev", float "cs", bool "bic", string "cplace", bool "d2", int "kernS", int "kernI", int "resType", bool "interlaced")
{
diameter  = default (diameter,      11)
sDev      = default (sDev,        31.1)
iDev      = default (iDev,        15.1)
d2        = default (d2,          true)
kernS     = default (kernS,          8)
kernI     = default (kernI,          3)
restype   = default (restype,        0)
bic       = default (bic,         true)
cplace    = default (cplace,   "MPEG2")
interlace = default (interlaced, false)

avs25   = VersionNumber() < 2.6
input = interlace ? input.SeparateFields() : input
sisyuy2 = input.isyuy2()
input = sisyuy2 && !avs25 ? input.converttoyv16() : input

chroma = false

sisphbd = AvsPlusVersionNumber > 2294
sisfullchr = sisphbd ? input.is444() : avs25 ? false : input.isyv24()
sislumaonly = sisphbd ? input.isy() : avs25 ? false : input.isy8()
Assert(!sislumaonly, "why you use this on no chroma clip?!")

y=avs25 ? input : sisphbd ? input.converttoy() : input.converttoy8()
u=avs25 ? input.utoy() : sisphbd ? input.ExtractU() : input.utoy8()
v=avs25 ? input.vtoy() : sisphbd ? input.ExtractV() : input.vtoy8()
cshift = (cplace == "MPEG1" && sh_is420(input)) || sisfullchr ? 0 : -0.5
ych = sisfullchr ? y : bic ? y.BicubicResize(u.width(), v.height(), 1, 0, src_left=cshift) : y.BilinearResize(u.width(), v.height(), src_left=cshift)
u=u.svsTBilateral(diameterL=diameter, sDevL=sDev, iDevL=iDev, csL=cs, d2=d2, chroma=chroma, ppclip=ych, kernS=kernS, kernI=kernI, resType=resType)
v=v.svsTBilateral(diameterL=diameter, sDevL=sDev, iDevL=iDev, csL=cs, d2=d2, chroma=chroma, ppclip=ych, kernS=kernS, kernI=kernI, resType=resType)
YToUV(u,v,y)
sisyuy2 ? converttoyuy2() : last
interlace ? Weave() : last
}


# chromasidebleed2 v1.12, similar to chromasidebleed()
function chromasidebleed2(clip input, float "sigmaS", float "sigmaR", int "algorithm", int "PBFICnum", bool "bic", string "cplace", bool "interlaced")
{
bic       = default (bic,         true)
cplace    = default (cplace,   "MPEG2")
interlace = default (interlaced, false)

input = interlace ? input.SeparateFields() : input
sisyuy2 = input.isyuy2()
input = sisyuy2 ? input.converttoyv16() : input

sisfullchr = sh_is444(input)
sislumaonly = sh_isy(input)
Assert(!sislumaonly, "why you use this on no chroma clip?!")

y=input.sh_ConvertToY()
u=input.sh_ExtractU()
v=input.sh_ExtractV()
cshift = (cplace == "MPEG1" && sh_is420(input)) || sisfullchr ? 0 : -0.5
ych = sisfullchr ? y : bic ? y.BicubicResize(u.width(), v.height(), 1, 0, src_left=cshift) : y.BilinearResize(u.width(), v.height(), src_left=cshift)
u=u.Bilateral(ych, sigmaSY=sigmaS, sigmaRY=sigmaR, algorithmY=algorithm, PBFICnumY=PBFICnum)
v=v.Bilateral(ych, sigmaSY=sigmaS, sigmaRY=sigmaR, algorithmY=algorithm, PBFICnumY=PBFICnum)
YToUV(u,v,y)
sisyuy2 ? converttoyuy2() : last
interlace ? Weave() : last
}


#########
# Comb wrapper function

function sComb(clip clip, bool "DeCrawing", bool "DeRainbowing", int "LRepair", int "CRepair", bool "ntsccombmask", clip "exmask") {
DeCrawing = default (DeCrawing, true)
ntsccombmask = default (ntsccombmask, false)
DeRainbowing = default (DeRainbowing, true)
LRepair = default (LRepair, ntsccombmask ? 7 : DeCrawing ? 2 : 0)
CRepair = default (CRepair, ntsccombmask ? 5 : 0)
sisphbd = AvsPlusVersionNumber > 2294
avs26   = !(VersionNumber() < 2.6)
clip
sis422  = avs26 ? isyv16() : false
Assert((isyv12 || sis422), "sComb: only yv12 and yv16 is supported")
isexmask = defined(exmask)
prefil = !isexmask && ntsccombmask ? isyuy2(clip) ? last.HQdn3d_2().FFT3DFilter().tweak(sat=1.5) : last.HQdn3d().sneo_FFT3D().tweak(sat=1.5) : nop()
iqchr  = !isexmask && ntsccombmask ? prefil.SwapUV().Tweak(hue=-33) : nop()
I = !isexmask && ntsccombmask ? sisphbd ? iqchr.ExtractU().sypixsub(2,2) : avs26 ? iqchr.utoy8().sypixsub(2,2) : iqchr.utoy().sypixsub(2,2) : nop()
Q = !isexmask && ntsccombmask ? sisphbd ? iqchr.ExtractV().sypixsub(2,2) : avs26 ? iqchr.Vtoy8().sypixsub(2,2) : iqchr.Vtoy().sypixsub(2,2) : nop()
m = !isexmask && ntsccombmask ? ytouv(i,q,prefil).sypixsub(2).mt_edge("min/max", 0, 15, 0, 10,u=3,v=3).mt_expand(128,128,y=2,u=3,v=3).mt_expand(128,mode="horizontal",u=2,v=2).mt_inpand(128,mode="horizontal",u=2,v=2) : nop()
mU = !isexmask && ntsccombmask ? sisphbd ? m.ExtractU() : avs26 ? m.utoy8() : m.utoy() : nop()
mV = !isexmask && ntsccombmask ? sisphbd ? m.ExtractV() : avs26 ? m.vtoy8() : m.vtoy() : nop()
y = !isexmask && ntsccombmask ? Overlay(mu,mv,mode="add").Spline36Resize(width(),Height(),0.5) : nop()
m = !isexmask && ntsccombmask ? sisphbd ? m.ConvertToY() : avs26 ? m.ConvertToY8() : m : nop()
uv=!isexmask && ntsccombmask ? m.Spline36Resize(mu.width(),mu.Height(),-0.5) : nop()
m=!isexmask && ntsccombmask ? ytouv(uv,uv,y) : exmask

DeRainbowing && ntsccombmask ? TComb(mode=1) : last
SeparateFields()
oriFiel=last
DeCrawing ? DDComb(static=true,strong=true,checkmate=ntsccombmask) : last
DeRainbowing ? ASTDRmc(edgemprefil=oriFiel,chroma=true, nomask=isexmask || ntsccombmask) : last
isexmask || ntsccombmask ? mt_merge(oriFiel,last,m.SeparateFields(),u=3,v=3) : last
Weave()
LRepair==0 && CRepair==0 ? last : last.Repair(clip,LRepair,CRepair)
}


# scombmask by RF
# v1.17
function scombmask(clip c, float "ythr", float "ythr2", float "ythr3", float "ythr4", float "cthr", bool "ntsc", int "prefilter", bool "yexpand")
{
sisphbd = AvsPlusVersionNumber > 2294
sisavs26   = !(VersionNumber() < 2.6)
prefil=Default(prefilter,0)
ythr=Default(ythr,prefil > 0 ? 6 : 2) #first threshold for chroma Minimal changes between Pixels
ythr2=Default(ythr2,prefil > 0 ? 2 : 6) #threshold for chroma changes vs luma changes
cthr=Default(cthr,10)
yexpand=Default(yexpand,false)
ymaskb=ythr!=0
cmaskb=cthr!=0
c

Assert(IsPlanar() && !IsRGB(), "scombmask: Planar YUV input only")

fullchr = sisphbd ? is444() : sisavs26 ? isyv24() : false
chr420  = sisphbd ? is420() : isyv12()
chr422  = sisphbd ? is422() : sisavs26 ? isyv16() : false
nochr   = sisphbd ?   isy() : sisavs26 ? isy8() : false

Assert(!nochr, "scombmask: not work with Greyscale video")

ntsc = default (ntsc, !((framerate()==50 || framerate()==25) && Height()!=480))
prefil > 0 ? sminideen(2,cmaskb ? 10 : 0,ymaskb ? 10 : 0) : last
prefil > 1 && ymaskb ? Tweak(sat=1.5) : last
prefil > 2 ? MinBlur(uv=ymaskb ? 3 : 0,y=cmaskb ? 3 : 0) : last
iqchr  = ymaskb && ntsc ? SwapUV().Tweak(hue=-33) : last

Y = sisphbd ? ConvertToY() : sisavs26 ? ConvertToY8() : last
I = sisphbd ? iqchr.ExtractU() : sisavs26 ? iqchr.utoy8() : iqchr.utoy()
Q = sisphbd ? iqchr.ExtractV() : sisavs26 ? iqchr.vtoy8() : iqchr.vtoy()

YD = prefil !=0 ? Y.DDSharp().sypixsub(2,left=false) : Y.sypixsub(2,left=false)
YDV = prefil !=0 ? Y.DDSharp().sypixsub(2,2,left=false,top=false) : YD
Chrm=sisavs26 ? YD.mt_lut("x "+string(cthr)+" scalef > range_max x "+string(cthr/2)+" scalef < 0 range_max x "+string(cthr)+" scalef - range_max "+string(cthr/2)+" scalef "+string(cthr)+" scalef - / * -  ? ?", use_expr=2) : YD.mt_lut("x "+string(cthr)+" > 255 x "+string(cthr/2)+" < 0 255 x "+string(cthr)+" - 255 "+string(cythr/2)+" "+string(cthr)+" - / * -  ? ?")
YFIQ =Chrm.BilinearResize(I.width(),Q.Height(),chr422 || chr420 ? -0.5 : fullchr ? undefined : -1.5)

Chr = ymaskb ? !ntsc ? sisavs26 ? mt_lutxy(I,Q, "x range_half - abs y range_half - abs +", use_expr=1) : mt_lutxy(I,Q, "x 128 - abs y 128 - abs +") : sisavs26 ? mt_lutxy(I,Q, "x 0.999999084248 * y -0.001353330381 * -", use_expr=1) : mt_lutxy(I,Q, "x 0.999999084248 * y -0.001353330381 * -") : nop()
chrd = ymaskb ? prefil !=0 ? Chr.DDSharp().sypixsub(2,2,left=false,top=ntsc) : Chr.sypixsub(2,2,left=false,top=ntsc) : nop()
ym = sisavs26 ? chrd.mt_lut("x "+string(ythr)+" scalef > range_max x "+string(ythr/2)+" scalef < 0 range_max x "+string(ythr)+" scalef - range_max "+string(ythr/2)+" scalef "+string(ythr)+" scalef - / * -  ? ?", use_expr=2) : chrd.mt_lut("x "+string(ythr)+" > 255 x "+string(ythr/2)+" < 0 255 x "+string(ythr)+" - 255 "+string(ythr/2)+" "+string(ythr)+" - / * -  ? ?")
chrfy = ymaskb ? ym.BilinearResize(width(),Height(),chr422 || chr420 ? 0.25 : fullchr ? undefined : 0.375) : nop()
chrfy = ymaskb ? mt_logic(chrfy,sisavs26 ? YDV.mt_lut("x "+string(ythr2)+" scalef > range_max x "+string(ythr2/2)+" scalef < 0 range_max x "+string(ythr2)+" scalef - range_max "+string(ythr2/2)+" scalef "+string(ythr2)+" scalef - / * -  ? ?", use_expr=2) : YDV.mt_lut("x "+string(ythr2)+" > 255 x "+string(ythr2/2)+" < 0 255 x "+string(ythr2)+" - 255 "+string(ythr2/2)+" "+string(ythr2)+" - / * -  ? ?"),"min") : nop()
chrfy = ymaskb ? prefil > 0 ? chrfy : mt_logic(chrfy,y,"min") : ym
ytouv(cmaskb ? YFIQ : I,cmaskb ? YFIQ : Q,ymaskb ? chrfy : Y)
ymaskb && yexpand ? mt_expand(128,mode="horizontal",u=cmaskb ? 2 : 1,v=cmaskb ? 2 : 1).mt_expand(128,mode="horizontal",u=cmaskb ? 2 : 1,v=cmaskb ? 2 : 1) : last
}


# filtering with some borders by A.SONY
Function filtering_wsb (clip src, string "filter", int "oneborder", clip "linesm", clip "clip4lines", int "mmy", bool "mmLuma", int "mmuv", bool "minflate", int "bordertype", int "borderrad", int "leftrad", int "toprad", int "rightrad", int "bottomrad")
{
oneborder = Default (oneborder,   2)
mmLuma    = Default (mmLuma,  false)
minflate  = Default (minflate, true)
mmuv      = Default (mmuv, mmLuma ? 3 : 2)
mmy       = Default (mmy,         3)
bordertyp = Default (bordertype,  1)
borderrad = Default (borderrad,   0)
filter    = Default (filter, defined(linesm) ? "yahr3.svsTBilateral(5,5,0.9,0.9,5,5,0.7,chroma=false)" : \
                                             """FineDehaloanalog(exdehalo="VHSHaloremover(2,2,200,100,0.5).yahr2(32)")""")
minf = defined(linesm) ? minflate ? linesm.mt_inflate(155,155,u=mmLuma || mmuv!=3 ? 1 : 3 ,v=mmLuma || mmuv!=3 ? 1 : 3) : linesm : nop()

src
bordertyp==0 ? sh_Padding(oneborder,oneborder,oneborder,oneborder) : AddBorders(oneborder,oneborder,oneborder,oneborder,bordertyp==1 ? undefined : bordertyp==2 ? color_white : bordertyp)
eval(filter)
Crop(oneborder,oneborder,-oneborder,-oneborder, align=true)
 
sisphbd = AvsPlusVersionNumber > 2294
sispLBox = sisphbd ? (AvsPlusVersionNumber > 3042) : false

sisavs26=!(VersionNumber() < 2.6)
sislumaonly = sisphbd ? src.isy() : sisavs26 ? src.isy8() : true

leftrad=defined(leftrad) ? leftrad : borderrad
toprad=defined(toprad) ? toprad : borderrad
rightrad=defined(rightrad) ? rightrad : borderrad
bottomrad=defined(bottomrad) ? bottomrad : borderrad

minf = borderrad != 0 && !(defined(linesm)) ? sislumaonly ? src : sisphbd ? src.converttoy() : src.converttoy8() : minf
minf = borderrad != 0 && !(defined(linesm)) ? sispLBox ? LetterBox(BlankClip(minf, Color_yuv=$ffffff), leftrad, toprad, rightrad, bottomrad, Color_yuv=$000000) : LetterBox(BlankClip(minf, Color_yuv=$ffffff), leftrad, toprad, rightrad, bottomrad,$000000) : minf
minf = borderrad != 0 && !(defined(linesm)) && !sispLBox ? sisphbd ? minf.mt_lut("x range_half > range_max x ?", use_expr=2) : minf.mt_lut("x 128 > 255 x ?") : minf
borderrad != 0 || defined(linesm) ? mt_Merge(last, defined(clip4lines) ? clip4lines : src, minf,y=mmy,luma=mmLuma,u=mmuv,v=mmuv) : last
}


# filtering with black borders by A.SONY
Function filtering_wbb (clip src, string "filter", int "oneborder", clip "linesm", clip "clip4lines", int "mmy", bool "mmLuma", int "mmuv", bool "minflate", int "borderrad", int "leftrad", int "toprad", int "rightrad", int "bottomrad")
{
filtering_wsb(src,filter,oneborder,linesm,clip4lines,mmy,mmLuma,mmuv,minflate, 1, borderrad, leftrad, toprad, rightrad, bottomrad)
}


# filtering without borders
# 1.1
Function filtering_wob (clip src, string "filter", int "left", int "top", int "right", int "bottom", bool "croptest")
{
left=Default(left,0)
top=Default(top,0)
right=Default(right,0)
bottom=Default(bottom,0)
croptest=Default(croptest,false)
src2crop=croptest ? src.Invert() : src
src
crop(left, top, -right, -bottom)
croptest ? last : eval(filter)
left > 0 ? src2crop.crop(0,top,-(Width(src)-left),-bottom).StackHorizontal(last) : last
right > 0 ? last.StackHorizontal(src2crop.Crop(Width(src)-right,top,0,-bottom)) : last
top > 0 ? src2crop.crop(0,0,0,-(Height(src)-top)).StackVertical(last) : last
bottom > 0 ? last.StackVertical(src2crop.Crop(0,Height(src)-bottom,0,0)) : last
}


##############
# sypixsub 1.35, Subtracting one luma pixel with the neighboring pixel on the X or the Y
Function sypixsub(clip clip, int "X", int "Y", bool "expr", bool "left", bool "top")
{
X=Default(X, 1) #set the "X" to 2 will make it 2 pass since the subtract mode in overlay ignore the negative result of subtracting, set it to -1 and will show the negative result only
Y=Default(Y, 0) #same as "X" parameter
expr=Default(expr, true)
top=Default(top, true)
left=Default(left, true)
sisphbd = AvsPlusVersionNumber > 2294
expr=sisphbd ? expr : false

Assert(!(X>2 || X<-1 || Y>2 || Y<-1), "sypixsub: X and Y modes must be between -1 to 2")
Assert(!(X==0 && Y==0), "sypixsub: why you use sypixsub then?!!!!")

sislumaonly = sisphbd ? clip.isy() : VersionNumber() < 2.6 ? true : clip.isy8()
c= sislumaonly ? clip : sisphbd ? clip.converttoy() : clip.converttoy8()
Xexp = X==-1 ? "x[" + string(left ? "-1" : "1") + ",0] x -" : X==0 ? "" : "x x[" + string(left ? "-1" : "1") + ",0] -" + string(X>1 ? " abs" : "")
Yexp = Y==-1 ? " x[0," + string(top ? "-1" : "1") + "] x -" : Y==0 ? "" : " x x[0," + string(top ? "-1" : "1") + "] -" + string(Y>1 ? " abs" : "")
expr ? c.Expr(Xexp + Yexp + (Y != 0 && X != 0 ? " +" : "")) : eval("""
c
X != 0 ? PointResize(Width(), Height(), src_left=left ? -1 : 1) : last
Xsub1 = X != 0 ? overlay(c,last,mode="Subtract") : last
Xsub2 = X == -1 || X > 1 ? overlay(last,c,mode="Subtract") : nop()
X > 1 ? overlay(Xsub1,Xsub2,mode="add") : X == -1 ? Xsub2 : Xsub1
h=last
Y != 0 ? c : last
Y != 0 ? PointResize(Width(), Height(), src_top=top ? -1 : 1) : last
Ysub1 = Y != 0 ? overlay(c,last,mode="Subtract") : last
Ysub2 = Y == -1 || Y > 1 ? overlay(last,c,mode="Subtract") : nop()
Y > 1 ? overlay(Ysub1,Ysub2,mode="add") : Y == -1 ? Ysub1 : Ysub2

Y != 0 && X != 0 ? overlay(h,last,mode="add") : last
""")
sislumaonly ? last : sisphbd ? CombinePlanes(last,clip,planes="YUV",sample_clip=clip) : YToUV(clip.UToY8(),clip.VToY8(),last)
}


# LUTComb by real.finder
# LUTComb wrapper for LUTDeRainbow and LUTDeCrawl, it can used with MC
# v1.13

function LUTComb(clip input, float "cthresh", float "ythresh", bool "y", bool "linkUV", bool "mask", float "dythresh", float "dcthresh", float "maxdiff", 
	          \ float "scnchg", bool "usemaxdiff", bool "dmask", bool "DeCrawing", bool "DeRainbowing", bool "mc", int "thSAD", clip "prefil", bool "chroma", bool "smoothmask") {

sisfield = input.IsFieldBased()

DeCrawing = default (DeCrawing, true)
DeRainbowing = default (DeRainbowing, true)
Assert(!(!DeCrawing && !DeRainbowing), "why do you use LUTComb then?!")
mc = default (mc, true)
chroma   = default(chroma, true)

prefil    = mc ? defined(prefil) ? prefil : chroma ? sisfield ? input.MinBlur(3,y=2).Blur(1) : input.MinBlur(3,blurrep=true) : input.Blur(1.5) : nop()
masuper = mc ? prefil.MSuper() : nop()
mcsuper = mc ? input.MSuper(levels=1) : nop()
 
b1ve = mc ? sisfield ? MAnalyse(masuper.selecteven(), delta=1, truemotion = true, isb = true, chroma=chroma) : MAnalyse(masuper, delta=1, truemotion = true, isb = true, chroma=chroma) : nop()
b1vo = mc ? sisfield ? MAnalyse(masuper.selectodd(), delta=1, truemotion = true, isb = true, chroma=chroma) : nop() : nop()
f1ve = mc ? sisfield ? MAnalyse(masuper.selecteven(), delta=1, truemotion = true, isb = false, chroma=chroma) : MAnalyse(masuper, delta=1, truemotion = true, isb = false, chroma=chroma) : nop()
f1vo = mc ? sisfield ? MAnalyse(masuper.selectodd(), delta=1, truemotion = true, isb = false, chroma=chroma) : nop() : nop()
 
b1ce = mc ? sisfield ? input.selecteven().MCompensate(mcsuper.selecteven(), b1ve, thSAD=thSAD) : input.MCompensate(mcsuper, b1ve, thSAD=thSAD) : nop()
b1co = mc ? sisfield ? input.selectodd().MCompensate(mcsuper.selectodd(), b1vo, thSAD=thSAD) : nop() : nop()
f1ce = mc ? sisfield ? input.selecteven().MCompensate(mcsuper.selecteven(), f1ve, thSAD=thSAD) : input.MCompensate(mcsuper, f1ve, thSAD=thSAD) : nop()
f1co = mc ? sisfield ? input.selectodd().MCompensate(mcsuper.selectodd(), f1vo, thSAD=thSAD) : nop() : nop()

org_minus=mc ? sisfield ? interleave(b1ce,b1co) : b1ce : input.Trim(0,-1)+input.Trim(0,input.framecount-2)
org_minus=!mc && sisfield ? org_minus.Trim(0,-1)+org_minus.Trim(0,input.framecount-2) : org_minus
org_plus=mc ? sisfield ? interleave(f1ce,f1co) : f1ce : input.Trim(sisfield ? 2 : 1,0)+input.Trim(input.framecount-(sisfield ? 2 : 1),0)

input

DeCrawing ? LUTDeCrawl(dythresh, dcthresh, maxdiff, scnchg, usemaxdiff, dmask, org_minus, org_plus, smoothmask) : last
DeRainbowing ? LUTDeRainbow(cthresh, ythresh, y, linkUV, mask, org_minus, org_plus) : last
}


# sGConvolution by R.F
# v1.02
function sGConvolution (clip clp, string "matrix", string "UVmatrix", float "bias", float "divisor", bool "auto", bool "luma", bool "chroma", bool "alpha")
{
sisphbd = AvsPlusVersionNumber > 2294
sisavs26   = !(VersionNumber() < 2.6)
sispngc = AvsPlusVersionNumber >= 2768
clp.isrgb32 ? sispngc ? clp.GeneralConvolution(bias,matrix,divisor,auto,luma,chroma,alpha) : clp.GeneralConvolution(bias,matrix,divisor,auto) : \
eval("""
Assert(clp.isyuv(), "sGConvolution: only work with YUV and RGB32" )
fullchr = sisphbd ? clp.is444() : sisavs26 ? clp.isyv24() : false
sislumaonly = sisphbd ? clp.isy() : sisavs26 ? clp.isy8() : false

luma = default (luma, true)
chroma = default (chroma, false)
chroma = sislumaonly ? false : chroma
UVmatrix = default (UVmatrix, matrix)
bias=defined(bias) && !sispngc ? round(bias) : bias

y=!sispngc ? sisphbd ? clp.ExtractY() : sisavs26 ? clp.converttoy8() : clp.ConvertToYV12() : clp
u=!sispngc ? sisphbd ? clp.ExtractU() : sisavs26 ? clp.UToY8() : clp.UToY().ConvertToYV12() : nop()
v=!sispngc ? sisphbd ? clp.ExtractV() : sisavs26 ? clp.VToY8() : clp.VToY().ConvertToYV12() : nop()

yc=luma ? sispngc ? y.GeneralConvolution(bias,matrix,divisor,auto,true,false,alpha) : MergeRGB(y,y,y).GeneralConvolution(bias,matrix,divisor,auto).ShowRed(sisavs26 ? "Y8" : "YV12") : y
uv=sispngc ? chroma ? yc.GeneralConvolution(bias,UVmatrix,divisor,auto,false,true,alpha) : yc : chroma ? MergeRGB(u,v,v).GeneralConvolution(bias,UVmatrix,divisor,auto) : nop()
uv=sispngc ? uv : chroma ? Interleave(uv.ShowRed(sisavs26 ? "Y8" : "YV12"),uv.ShowGreen(sisavs26 ? "Y8" : "YV12")) : nop()

sispngc ? uv : YToUV (chroma ? uv.SelectEven() : u, chroma ? uv.SelectOdd() : v, yc)

""")

}


# AnimeMask3 v1.0
# based on AnimeMask2
Function AnimeMask3(clip c, float "hr", float "vr", string "_expr", int "mode")
{
    Assert(IsYUV(c) && IsPlanar(c), "AnimeMask3: clip must be in YUV planar format.")

    hr = Default(hr, 1.2)
    vr = Default(vr, hr)
    mode = Default(mode, -1)

    Assert(hr > 0.0 && vr > 0.0, "AnimeMask3: r must be positive value.")
    Assert(mode == -1 || mode == 1, "AnimeMask3: mode must be either -1 or 1.")

    input = sh_ConvertToY(c)

    w = Width(input)
    h = Height(input)

    BicubicResize(input, Round(w / hr), Round(h / vr), 1.0 / 3.0, 1.0 / 3.0)
    smooth = BicubicResize(w, h, 1, 0)
    smoother = BicubicResize(w, h, 1.5, -0.25)

    calc_expr = (Defined(_expr)) ? (mode == 1) ? ("x y - " + _expr) : ("y x - " + _expr) :
    \ (mode == 1) ? ("x y -") : ("y x -")

    return mt_lutxy(smooth, smoother, calc_expr, use_expr=1)
}


# AnimeMask4 v1.0
# based on AnimeMask3
Function AnimeMask4(clip c, bool "hm", bool "vm", string "_expr", int "mode")
{
    Assert(IsYUV(c) && IsPlanar(c), "AnimeMask4: clip must be in YUV planar format.")

    hm = Default(hm, true)
    vm = Default(vm, hm)
    mode = Default(mode, -1)

    Assert(!(!hm && !vm), "AnimeMask4: you cant have both hm and vm as false.")
    Assert(mode == -1 || mode == 1, "AnimeMask3: mode must be either -1 or 1.")

    input = sh_ConvertToY(c)

    input
    smooth = hm && !vm ? Blur(1,0) : !hm && vm ? Blur(0,1) : Blur(1)
    smoother = hm && !vm ? Blur(1.58,0) : !hm && vm ? Blur(0,1.58) :Blur(1.58)

    calc_expr = (Defined(_expr)) ? (mode == 1) ? ("x y - " + _expr) : ("y x - " + _expr) :
    \ (mode == 1) ? ("x y -") : ("y x -")

    return mt_lutxy(smooth, smoother, calc_expr, use_expr=1)
}


# real edge mask v1.1
function SRFEdgeMask(clip clip, float "hr", float "vr", float "strength", int "maskfrom", string "cplace", bool "subup", bool "FastHBD")
{
cplace  = default (cplace, "MPEG2")
hr = Default(hr, 2)
vr = Default(vr, hr)
strength = Default(strength, 55)
maskfrom = Default(maskfrom, 1) # 0=luma only, 1=luma+chroma in Y, 2=chroma only in Y, 3=luma+chroma in YUV
nochr = sh_isy(clip)
maskfrom = nochr ? 0 : maskfrom
FastHBD = Default(FastHBD, true)

sisphbd  = AvsPlusVersionNumber > 2294
sBitsPerComponent = sisphbd ? BitsPerComponent(clip) : 8
dofastHBD = FastHBD && sBitsPerComponent != 8

strexps = string(strength)+" *"
mask = "AnimeMask3(hr,vr,strexps)"
subup = default(subup, true ) #true = luma mask from luma and chroma, false = chroma mask from luma and chroma (for maskfrom=1 only, will do nothing with others)

cshift = maskfrom != 1 ? nop() : (cplace == "MPEG1" && sh_is420(clip)) || sh_is444(clip) ? 0 : subup ? 0.25 : -0.5

ClLBD=dofastHBD ? clip.Convertbits(8) : clip

ULBD=nochr ? nop() : sh_ExtractU(ClLBD)
VLBD=nochr ? nop() : sh_ExtractV(ClLBD)
YLBD=nochr ? ClLBD : sh_ConvertToY(ClLBD)
 
U_D = maskfrom == 0 ? nop() : ULBD.mt_lut("x range_half < range_half x - 2 * 0 ?", use_expr=2)
 
U_U = maskfrom == 0 ? nop() : ULBD.mt_lut("x range_half > x range_half - 2 * 0 ?", use_expr=2)

V_D = maskfrom == 0 ? nop() : VLBD.mt_lut("x range_half < range_half x - 2 * 0 ?", use_expr=2)
 
V_U = maskfrom == 0 ? nop() : VLBD.mt_lut("x range_half > x range_half - 2 * 0 ?", use_expr=2)

expandmode = hr==1 && vr !=1 ? "vertical"  : hr!=1 && vr ==1 ? "horizontal" : "both"
blurh = hr==1 ? 0 : 1
blurv = vr==1 ? 0 : 1

Uo_mask=maskfrom == 0 ? nop() : mt_logic(eval("U_D."+mask).mt_expand(128,mode=expandmode).Blur(blurh,blurv),eval("U_U."+mask).mt_expand(128,mode=expandmode).Blur(blurh,blurv),"min")
Vo_mask=maskfrom == 0 ? nop() : mt_logic(eval("V_D."+mask).mt_expand(128,mode=expandmode).Blur(blurh,blurv),eval("V_U."+mask).mt_expand(128,mode=expandmode).Blur(blurh,blurv),"min")

Ui_D = maskfrom == 0 ? nop() : U_D.invert()
Ui_U = maskfrom == 0 ? nop() : U_U.invert()
Vi_D = maskfrom == 0 ? nop() : V_D.invert()
Vi_U = maskfrom == 0 ? nop() : V_U.invert()

Ui_mask=maskfrom == 0 ? nop() : mt_logic(eval("Ui_D."+mask).mt_expand(128,mode=expandmode).Blur(blurh,blurv),eval("Ui_U."+mask).mt_expand(128,mode=expandmode).Blur(blurh,blurv),"min")
Vi_mask=maskfrom == 0 ? nop() : mt_logic(eval("Vi_D."+mask).mt_expand(128,mode=expandmode).Blur(blurh,blurv),eval("Vi_U."+mask).mt_expand(128,mode=expandmode).Blur(blurh,blurv),"min")

U_mask=maskfrom == 0 ? nop() : mt_logic(Ui_mask.mt_expand(mode=expandmode),Uo_mask.mt_expand(mode=expandmode),"min")
V_mask=maskfrom == 0 ? nop() : mt_logic(Vi_mask.mt_expand(mode=expandmode),Vo_mask.mt_expand(mode=expandmode),"min")
UV_mask=maskfrom == 0 ? nop() : mt_logic(U_mask.mt_expand(128,mode=expandmode).Blur(blurh,blurv),V_mask.mt_expand(128,mode=expandmode).Blur(blurh,blurv),"min")

Yo_mask=maskfrom == 2 ? nop() : eval("YLBD."+mask)
Yi_mask=maskfrom == 2 ? nop() : eval("YLBD.invert()."+mask)
Y_mask=maskfrom == 2 ? nop() : mt_logic(Yi_mask.mt_expand(mode=expandmode),Yo_mask.mt_expand(mode=expandmode),"min")

maskfrom == 0 ? Y_mask : maskfrom == 2 ? UV_mask : maskfrom == 3 ? YToUV(UV_mask, UV_mask, Y_mask) : subup ? mt_logic(UV_mask.BilinearResize(Width(YLBD),Height(YLBD),src_left=cshift), Y_mask, "max") : mt_logic(UV_mask, Y_mask.BilinearResize(Width(ULBD),Height(VLBD),src_left=cshift), "max")
dofastHBD ? Convertbits(sBitsPerComponent) : last
}

# SRFEdgeMask2 v1.1
# similar to SRFEdgeMask
function SRFEdgeMask2(clip clip, bool "hm", bool "vm", float "strength", int "maskfrom", string "cplace", bool "subup", bool "FastHBD")
{
hm = Default(hm, true)
vm = Default(vm, hm)
Assert(!(!hm && !vm), "SRFEdgeMask2: you cant have both hm and vm as false.")
cplace  = default (cplace, "MPEG2")
maskfrom = Default(maskfrom, 0) # 0=luma only, 1=luma+chroma in Y, 2=chroma only in Y, 3=luma+chroma in YUV
strength = Default(strength, 64)
nochr = sh_isy(clip)
maskfrom = nochr ? 0 : maskfrom
FastHBD = Default(FastHBD, false)

sisphbd  = AvsPlusVersionNumber > 2294
sBitsPerComponent = sisphbd ? BitsPerComponent(clip) : 8
dofastHBD = FastHBD && sBitsPerComponent != 8

strexps = string(strength)+" *"
mask = "AnimeMask4(hm,vm,strexps)"
subup = default(subup, true ) #true = luma mask from luma and chroma, false = chroma mask from luma and chroma (for maskfrom=1 only, will do nothing with others)

cshift = maskfrom != 1 ? nop() : (cplace == "MPEG1" && sh_is420(clip)) || sh_is444(clip) ? 0 : subup ? 0.25 : -0.5

ClLBD=dofastHBD ? clip.Convertbits(8) : clip

ULBD=nochr ? nop() : sh_ExtractU(ClLBD)
VLBD=nochr ? nop() : sh_ExtractV(ClLBD)
YLBD=nochr ? ClLBD : sh_ConvertToY(ClLBD)
 
U_D = maskfrom == 0 ? nop() : ULBD.mt_lut("x range_half < range_half x - 2 * 0 ?", use_expr=2)
 
U_U = maskfrom == 0 ? nop() : ULBD.mt_lut("x range_half > x range_half - 2 * 0 ?", use_expr=2)

V_D = maskfrom == 0 ? nop() : VLBD.mt_lut("x range_half < range_half x - 2 * 0 ?", use_expr=2)
 
V_U = maskfrom == 0 ? nop() : VLBD.mt_lut("x range_half > x range_half - 2 * 0 ?", use_expr=2)

expandmode = !hm && vm ? "vertical" : hm && !vm ? "horizontal" : "both"
blurh = hm ? 1 : 0
blurv = vm ? 1 : 0

Uo_mask=maskfrom == 0 ? nop() : mt_logic(eval("U_D."+mask).Blur(blurh,blurv),eval("U_U."+mask).Blur(blurh,blurv),"min")
Vo_mask=maskfrom == 0 ? nop() : mt_logic(eval("V_D."+mask).Blur(blurh,blurv),eval("V_U."+mask).Blur(blurh,blurv),"min")

Ui_D = maskfrom == 0 ? nop() : U_D.invert()
Ui_U = maskfrom == 0 ? nop() : U_U.invert()
Vi_D = maskfrom == 0 ? nop() : V_D.invert()
Vi_U = maskfrom == 0 ? nop() : V_U.invert()

Ui_mask=maskfrom == 0 ? nop() : mt_logic(eval("Ui_D."+mask).Blur(blurh,blurv),eval("Ui_U."+mask).Blur(blurh,blurv),"min")
Vi_mask=maskfrom == 0 ? nop() : mt_logic(eval("Vi_D."+mask).Blur(blurh,blurv),eval("Vi_U."+mask).Blur(blurh,blurv),"min")

U_mask=maskfrom == 0 ? nop() : mt_logic(Ui_mask.mt_expand(mode=expandmode),Uo_mask.mt_expand(mode=expandmode),"min")
V_mask=maskfrom == 0 ? nop() : mt_logic(Vi_mask.mt_expand(mode=expandmode),Vo_mask.mt_expand(mode=expandmode),"min")
UV_mask=maskfrom == 0 ? nop() : mt_logic(U_mask.Blur(blurh,blurv),V_mask.Blur(blurh,blurv),"min")

Yo_mask=maskfrom == 2 ? nop() : eval("YLBD."+mask)
Yi_mask=maskfrom == 2 ? nop() : eval("YLBD.invert()."+mask)
Y_mask=maskfrom == 2 ? nop() : mt_logic(Yi_mask.mt_expand(mode=expandmode),Yo_mask.mt_expand(mode=expandmode),"min")

maskfrom == 0 ? Y_mask : maskfrom == 2 ? UV_mask : maskfrom == 3 ? YToUV(UV_mask, UV_mask, Y_mask) : subup ? mt_logic(UV_mask.BilinearResize(Width(YLBD),Height(YLBD),src_left=cshift), Y_mask, "max") : mt_logic(UV_mask, Y_mask.BilinearResize(Width(ULBD),Height(VLBD),src_left=cshift), "max")
dofastHBD ? Convertbits(sBitsPerComponent) : last
}


# bleedingAnalogChromaFixer v1.0
Function bleedingAnalogChromaFixer(clip c, int "HDepth", clip "mask")
{
    Assert(!sh_isy(c), "bleedingAnalogChromaFixer: not work with Greyscale video")
    HDepth = default(HDepth, 16)
    Lw=width(c)
    Lh=height(c)
y=sh_ConvertToY(c)
u=sh_ExtractU(c)
v=sh_ExtractV(c)
    Cw=width(u)
    Ch=height(v)
swarpmask = default(mask, y.MiniDeen().SRFEdgeMask2(true, false,32).aWarpSharp2(depthv=0).Santiag().BilinearResize(Lw*4, Lh, 0.375).aBlur(type=3).MatchColorFormat(c)) #if you use external mask then it should be left aligned
yx4=y.BilinearResize(Lw*4, Lh, 0.375)
ux4=u.BilinearResize(Cw*4, Ch, 0.375)
vx4=v.BilinearResize(Cw*4, Ch, 0.375)
yuvx4=YToUV(ux4,vx4,yx4)
yuvx4.aWarp(swarpmask, depth=HDepth, depthvc=0, chroma=6, cplace="MPEG2")
u=sh_ExtractU().PointResize(Cw,Ch) #or z_PointResize(Cw,Ch, src_left=-1.5)
v=sh_ExtractV().PointResize(Cw,Ch)
YToUV(u,v,y)
}