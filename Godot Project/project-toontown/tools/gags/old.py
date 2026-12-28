"""Reads the measurements of the old gag models: points by node, and the frames of the ones that bend."""
import json,os,struct
PROPS=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..','assets','battle','props')
def points(name):
    """node name -> its corners, three to a triangle, in the node's own space"""
    b=open(os.path.join(PROPS,name+'.glb'),'rb').read(); n,=struct.unpack_from('<I',b,12); j=json.loads(b[20:20+n]); B=b[28+n:]
    def acc(i):
        a=j['accessors'][i]; v=j['bufferViews'][a['bufferView']]; o=v.get('byteOffset',0)+a.get('byteOffset',0); w={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']]; f={5121:'B',5123:'H',5125:'I',5126:'f'}[a['componentType']]; z=struct.calcsize('<'+f*w); st=v.get('byteStride',z)
        return [struct.unpack_from('<'+f*w,B,o+k*st) for k in range(a['count'])]
    out={}
    def walk(i,parent):
        x=j['nodes'][i]
        if 'mesh' in x:
            P=[]
            for p in j['meshes'][x['mesh']]['primitives']:
                V=acc(p['attributes']['POSITION']); P.append([V[k[0]] for k in acc(p['indices'])] if 'indices' in p else V)
            out[x['name'] if x['name']!='node' else parent]=P
        for c in x.get('children',[]): walk(c,x['name'])
    for r in j['scenes'][0]['nodes']: walk(r,'')
    return out
def frames(name):
    """node name -> surfaces -> frames -> corners"""
    b=open(os.path.join(PROPS,name+'.walk'),'rb').read(); at=8; fc,nc=struct.unpack_from('<II',b,at); at+=8; out={}
    for _ in range(nc):
        n,=struct.unpack_from('<H',b,at); at+=2; nm=b[at:at+n].decode(); at+=n; sc,=struct.unpack_from('<I',b,at); at+=4; S=[]
        for _ in range(sc):
            v,h=struct.unpack_from('<IB',b,at); at+=5; at+=8*v if h else 0; F=[]
            for f in range(fc):
                q=struct.unpack_from('<%df'%(v*3),b,at); at+=v*12; F.append([q[i:i+3] for i in range(0,v*3,3)])
            S.append(F)
        out[nm]=S
    return out
