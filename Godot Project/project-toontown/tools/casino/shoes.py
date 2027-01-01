# The High Roller shoes that the slot machine gives.  blender -b -P tools/casino/shoes.py -- FOLDER   (from the project folder)
import sys,os; exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','accessories','shoes.py'),encoding='utf8').read().split("\nif __name__")[0])
def diamonds(x,h,t,P,z):
    y=t*z[2]; q=.17; a=((x/q+(y+h)/(q*1.45)+100)%2)-1; b=((x/q-(y+h)/(q*1.45)+100)%2)-1; r=lay('#26232f',((a*b)>0,'#c9283a')); line=(np.abs(a)<.1)|(np.abs(b)<.1)|(np.abs(a)>.93)|(np.abs(b)>.93); r[line]=hexc('#f8c43c')
    lace=(t>.42)&(t<.72)&(np.abs(x)<.17); r[(t>.40)&(t<.73)&(np.abs(x)<.21)]=hexc('#26232f'); r[lace&((t*24)%1<.45)]=hexc('#ffffff'); r[t>.80]=hexc('#f8c43c'); r[np.abs(t-.80)<.012]=hexc('#fff3c0')
    r[h<.13]=hexc('#ffffff'); r[(h<.10)&(h>.07)]=hexc('#c9283a'); r[h<.015]=hexc('#c9cede'); r[h>z[1]-.05]=hexc('#f8c43c'); return r
os.makedirs(OUT,exist_ok=True); shoe('high_roller_hi_tops','boots_short','m',diamonds)
