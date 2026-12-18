// Native vector figures. All coordinates use the 502 pt text width.
#let ink = rgb("#162c3c")
#let muted = rgb("#485e6a")
#let teal = rgb("#006f6a")
#let orange = rgb("#ae471c")
#let faint = rgb("#d4dfe0")
#let at(x,y,body) = place(top+left,dx:x*1pt,dy:y*1pt,body)
#let txt(t, color:muted, bold:false, sz:8.5pt) = text(font:"Noto Sans",size:sz,fill:color,weight:if bold {"bold"} else {"regular"},t)
#let centerlab(x,y,t,w:40) = at(x - w/2,y,box(width:w*1pt,align(center,t)))
#let segment(x,y,x2,y2,c,thick:0.6pt) = at(x,y,line(end:((x2 - x)*1pt,(y2 - y)*1pt),stroke:c+thick))
#let dot(x,y,c,sq:false) = at(x - 3.2,y - 3.2,if sq {square(size:6.4pt,fill:c,stroke:white+0.6pt)}else{circle(radius:3.2pt,fill:c,stroke:white+0.6pt)})
#let prices(rows) = block(height:143pt,width:100%,above:3pt,below:3pt)[
  #let px(i)=41+i*68
  #let py(v)=110 - 1.13*v
  #at(0,-2,txt("Bits",bold:true))
  #for y in (0,20,40,60,80){
    segment(31,py(y),391,py(y),faint)
    centerlab(15,py(y)-4.5,txt(str(y)))
  }
  #for (i,r) in rows.enumerate(){
    centerlab(px(i),116,txt(str(r.at(0))))
    for (col,color) in ((1,teal),(2,orange)){
      if i>0 {segment(px(i - 1),py(rows.at(i - 1).at(col)),px(i),py(r.at(col)),color,thick:1.65pt)}
      dot(px(i),py(r.at(col)),color,sq:col==2)
    }
  }
  #at(398,py(rows.last().at(1))-5,txt("Decimal range",color:teal,bold:true))
  #at(398,py(rows.last().at(2))-5,txt("Dictionary",color:orange,bold:true))
  #centerlab(211,130,txt("Observations",bold:true),w:150)
]
#let comparison(counts) = block(height:204pt,width:100%,above:4pt,below:3pt)[
  #let left=129
  #let x(v) = left+2.35*v
  #let entry(i)=42+i*21
  #let names=("Decimal ranges","Weighted choices","Coordinates","Text or opaque IDs","Integer ranges","Digit strings","Dates and times","UUID, IPv4, MAC")
  #at(0,0,txt("Field type",bold:true))
  #dot(136,5,muted,sq:true)
  #at(144,0,txt("Datacraft",bold:true))
  #dot(214,5,teal)
  #at(222,0,txt("MDL with field names",color:teal,bold:true))
  #centerlab(408,0,txt("Datacraft",bold:true),w:57)
  #centerlab(449,0,txt("MDL",color:teal,bold:true))
  #centerlab(486,0,txt("Total",bold:true),w:32)
  #for v in (0,25,50,75,100){
    segment(x(v),31,x(v),198,faint)
    centerlab(x(v),16,txt(str(v)+"%"))
  }
  #for (i,name) in names.enumerate(){
    let (n,b,_,m)=counts.at(name)
    let a=x(100*b/n)
    let z=x(100*m/n)
    let y=entry(i)
    let label = if name == "Weighted choices" {"Dictionaries"} else if name == "Text or opaque IDs" {"Text or identifiers"} else {name}
    at(0,y - 5,txt(label,color:ink,sz:9pt))
    segment(a,y,z,y,teal,thick:1.3pt)
    dot(a,y,muted,sq:true)
    dot(z,y,teal)
    centerlab(408,y - 5,txt(str(b)))
    centerlab(449,y - 5,txt(str(m),color:teal,bold:true))
    centerlab(486,y - 5,txt(str(n),color:ink),w:32)
  }
]
#let sweep(rows) = block(height:193pt,width:100%,above:5pt,below:4pt)[
  #let px(i) = 41+i*43
  #let py(v) = 152 - 1.31*v
  #for v in (0,25,50,75,100) {
    segment(34,py(v),348,py(v),faint)
    centerlab(15,py(v)-5,txt(str(v)+"%"))
  }
  #for (i,r) in rows.enumerate(){
    centerlab(px(i),158,txt(str(r.at(0))))
    for (col,n,color) in ((2,24,teal),(3,46,muted),(4,46,orange)){
      let y=py(100*r.at(col)/n)
      if i>0{
        segment(px(i - 1),py(100*rows.at(i - 1).at(col)/n),px(i),y,color,thick:1.6pt)
      }
      dot(px(i),y,color,sq:col==4)
    }
  }
  #at(357,14,txt("Decimals, original names",bold:true))
  #at(357,26,txt("46 of 46 correct"))
  #at(357,43,txt("Coordinates, original names",color:teal,bold:true))
  #at(357,55,txt("19 of 24 correct",color:teal))
  #at(357,128,txt("Decimals, renamed “long”",color:orange,bold:true))
  #at(357,140,txt("6 of 46 correct",color:orange))
  #centerlab(192,175,txt("Adjustment for a matching field name (bits)",bold:true),w:290)
]
