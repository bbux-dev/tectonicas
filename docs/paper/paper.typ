#let data = json("results.json")
#let ink = rgb("#162c3c")
#let muted = rgb("#485e6a")
#let teal = rgb("#006f6a")
#let orange = rgb("#ae471c")
#let gridline = rgb("#cdd8db")
#let pale = rgb("#eaf4f2")
#let sans = "Noto Sans"
#let small(body, size: 8.7pt, color: muted, weight: "regular") = text(font: sans, size: size, fill: color, weight: weight, body)
#let label(body) = small(body, size: 8.6pt, weight: "medium", color: teal)
#let rule() = line(length:100%,stroke:0.55pt + gridline)
#set document(title: "From column types to test data: Minimum description length and limits on copying data", author:"fieldinfer project", keywords: ("minimum description length","type inference","test data","disclosure control"))
#set page(paper:"us-letter", margin:(x:55pt,top:64pt,bottom:60pt),
  header: context [
    #small([#text(weight:"bold",fill:teal)[FIELDINFER]  #h(5pt) · #h(5pt) DATA MANAGEMENT],size:8pt)
    #h(1fr)#small(if counter(page).get().first()==1 [RESEARCH PAPER  ·  DECEMBER 2026] else [COLUMN INFERENCE AND TEST DATA],size:8pt)
    #v(-4pt)#rule()
  ],
  footer: context [
    #rule()#v(-4pt)
    #small([Research manuscript #h(4pt) · #h(4pt) 13 December 2026],size:8pt)
    #h(1fr)#small([#counter(page).display("1") #h(2pt) of #h(2pt) #counter(page).final().first()],size:8pt)
  ])
#set text(font:"Libertinus Serif", size:11.35pt,fill:ink,lang:"en")
#set par(justify:true,leading:0.56em,spacing:0.78em)
#show raw: set text(font:"DejaVu Sans Mono",size:0.81em,fill:ink)
#show heading: it => {
  set par(justify:false)
  set text(font:sans,fill:ink,weight:"bold")
  block(above:12pt,below:7pt)[#text(size:if it.level==1 {16pt} else {11pt},it.body)]
}
#let sec(n,title) = heading(level:1)[#text(fill:teal)[#n]#h(9pt)#title]
#let sub(body) = heading(level:2,body)
#let cols(a,b) = grid(columns:(1fr,1fr),gutter:20pt,a,b)
#let note(tag,body) = block(above:5pt,below:9pt)[
  #set par(justify:false,leading:4.1pt)
  #label(tag) #h(2pt) #small(body, size:8.9pt)
]
#let cite(..ns) = text(fill:teal)[#box[\[#ns.pos().map(n=>str(n)).join(", ")\]]]
#let headingcell(t) = small(t, color:ink, weight:"bold")
#let tab(cols,aligns,..rows) = {
  set text(font:sans,size:9pt)
  set par(justify:false)
  table(columns:cols,align:aligns,inset:(x:5pt,y:4pt),stroke:none,
    fill:(x,y)=> if y==0 {pale} else {none},
    table.hline(stroke:0.8pt+teal),
    ..rows.pos(),table.hline(stroke:0.65pt+muted))
}
#let title = [From column types to test data]
#block(above:0pt,below:9pt)[
  #text(size:30pt,weight:"bold",tracking:-0.34pt)[#title]\
  #text(size:19.5pt,fill:teal)[Minimum description length and limits on copying data]
]
#small([fieldinfer project #h(6pt) · #h(6pt) Research study],size:9.5pt,weight:"medium")
#v(4pt)
#block(stroke:(left:2.3pt+teal),inset:(left:12pt,y:2pt),above:6pt,below:10pt)[
  #set text(size:10.2pt)
  #set par(leading:0.41em,spacing:0.58em)
  #small([ABSTRACT],weight:"medium",color:teal) #h(3pt)
  A value such as `42.15` could represent a temperature, a price, or a geographic coordinate. Its representation alone provides little evidence of its intended use. The other values in the same field, along with the field’s name, can help distinguish these possibilities.

  We propose a method for inferring data types from example records using the principle of minimum description length (MDL). The method considers primitive types, such as integers, floating-point numbers and strings, alongside structured types, such as dates, geographic coordinates and universally unique identifiers (UUIDs).

  For each candidate type, we estimate how many bits are needed to describe the type, its parameters and the observed values. The estimate includes the cost of encoding values that do not fit the proposed type. This provides a common unit of comparison across different types. We incorporate contextual evidence, such as field names, by adjusting the estimated cost.

  We evaluated the method on 300 columns from synthetic and public datasets. Among the 265 columns with supported types, our method correctly classified 86.4%, compared with 57.4% for Datacraft’s existing scoring method. Without field names, accuracy was 79.6%.

  The results suggest that the information needed to describe a field provides a useful measure of how well a proposed type explains its contents. They also reveal the limits of inference when different types can explain the same observations equally well.
]
#cols[
  #sec(1,[The problem])
  Suppose a developer needs test records for a table with event IDs, names and identification numbers. The developer cannot publish the names or query the original table during the test.

  A generator needs only the format to create new event IDs. To reproduce each name as often as it appeared in the table, the generator needs access to the names. A detector may miss the names if the header gives no information about the column.

  #sub[Two research questions]
  Q1. How accurately can one method distinguish ranges, formats and dictionaries of values? How much do column headers help?

  Q2. Can a generator produce useful records if it receives only a profile that omits the original values and field names?

  For Q1, we compared MDL with Datacraft’s original scorer. For Q2, we tested the installed fieldinfer library for Python and a separate adapter for Datacraft. The library checks the UUID format. It does not run the MDL scorer.
][
  #sec(2,[Prior work])
  With MDL, we compare the number of bits that each model needs to describe itself and the data #cite(1,2). Potter’s Wheel used MDL to infer the structure of a column during data cleaning #cite(3). We compared models for generating new values. Each model limits which values a test can include.

  The probabilistic model ptype distinguishes ordinary values, missing entries and anomalies #cite(4). Its extension ptype-cat identifies categories and their possible values #cite(5). FlashProfile identifies several patterns in strings #cite(6). We used a fixed set of models and estimated the cost of exceptions in bits.

  Sherlock infers what a column means from its features #cite(7). Sato also uses other columns in the table #cite(8). We measured the effect of a word in the header while keeping the values unchanged.

  DataSynthesizer adds noise to protect distributions before it generates records from a description of the data #cite(9). We tested which fields a generator could produce from a profile that excluded the original values. Section 5 describes which tests we could still run.
]
#v(9pt)
#rule()
#let track(t,a,b) = grid(columns:(95pt,155pt,1fr),align:left+horizon,
  small(t,color:teal,weight:"medium"),small(a,color:ink,size:9.1pt),small(b,color:ink,size:9.1pt))
#track([Q1. Column types],[We scored 300 columns.],[We checked the predicted types.])
#v(5pt)
#track([Q2. Disclosure],[We used fictional records.],[We checked for new UUIDs and copied values.])
#rule()
#note[Study design.][The adapter checks whether the profile permits it to generate each field. The type alone does not grant that permission.]
#pagebreak()
#sec(3,[How the scorer compares models])
Each model $M$ describes which values a generator can produce. A range includes all values between two limits in steps of a fixed size. A dictionary lists the observed values and assigns a probability to each one. A UUID model specifies a fixed format.

The scorer estimates the cost in bits for each model on the same $n$ observations. It selects the model with the lowest score $S(M)$. Both equations use logarithms to base 2.
#block(inset:(y:9pt,x:8pt),fill:rgb("#f3f7f7"),width:100%)[
  #set text(size:12.25pt)
  #set math.equation(numbering:"(1)")
  #align(center)[
    $ S(M) = F_M + k_M/2 log max(n, 2) + sum_(i in A_M) c_M(x_i) + E_M + p_M - h_M $
    $ E_M = log(n+1) + log binom(n,e) + sum_(i in B_M) 8 (op("len")(op("repr")(x_i)) + 1) $
  ]
]
#cols[
  #sub[Matches and exceptions]
  $F_M$ represents fixed costs, such as the cost of a dictionary or an alphabet. The next term adds a penalty for $k_M$ fitted parameters.

  $A_M$ lists the positions of values that match the model. In a uniform range of $r$ values, each match costs $c_M(x_i) = log r$ bits. In a dictionary, it costs $-log q_i$ bits. The fraction of matching entries with value $x_i$ is $q_i$.

  Equation 2 estimates the cost $E_M$ of recording the number of exceptions $e$, their positions $B_M$ and their values. Most models require a match for more than half the values. They allow some format errors. If no model qualifies, the scorer returns a generic list.
][
  #sub[How headers affect the score]
  For regional coordinates, the scorer adds $p_M=2$ bits to the cost of the same decimal range. If a word in the header matches an eligible model, the scorer subtracts $h_M=10$ bits by default.

  A header cannot make a model eligible. For example, the scorer excludes latitude if all values exceed 400.

  These estimates omit the cost of encoding the exact limits of a range. Equation 2 uses the number of characters in Python’s representation of each exception. The reduction for a header can make the score negative.

The scores rank models but do not give the probability of a correct prediction. To recover the data, we would need a complete encoding scheme.
]
#sub[How repeated prices affect the choice of model]
The prices 12.41, 12.46 and 12.54 span 14 possible values in steps of one cent. With one of each price, the range cost $log 3 + 3 log 14 + log 4 = 15.01$ bits. At that precision, the global latitude model covered 18,001 values and cost 44.41 bits. The regional model cost 17.01 bits.
#v(3pt)
#import "plots.typ": prices, comparison, sweep
#prices(data.prices)
#note[Figure 1.][We repeated each price equally often and kept the limits fixed. With six observations, the range cost 0.67 bits less than the dictionary. With nine observations, the dictionary cost 5.41 bits less than the range.]
The dictionary allows three prices and the range allows fourteen. The counts cannot establish which prices the business permits.

#pagebreak()
#sec(4,[How often did the scorer classify the 300 columns correctly?])
The benchmark contains 150 everyday columns and 150 tricky columns. It includes 251 synthetic columns and 49 columns from six public datasets. We gave each column equal weight, regardless of its size. We counted a prediction as correct if it matched any accepted label for that column in the benchmark. Eight columns had more than one accepted label.

For 265 columns, the scorer supports the type that the benchmark lists first. The other 35 have the primary label `none`. We counted these 35 separately because a plausible type can omit details such as the offset from UTC.

Datacraft selects the analyzer with the highest positive compatibility score. We converted its specifications to the labels that the benchmark uses. For MDL, we recorded the model with the lowest score, first without headers and then with headers. Neither test measured the quality of the records that a generator could produce.
#v(3pt)
#comparison(data.subsets)
#note[Figure 2.][The chart shows the percentage of correct predictions. The columns on the right list each method’s count and the size of each group. Both methods correctly identified all 12 columns of digit strings. Each of the 265 columns appears in one of the eight groups.]
#cols[
  #sub[Results for the same columns]
  With headers, MDL identified 229 of 265 columns correctly (86.4%). It matched the primary label for 227 columns and an alternative for two. Without headers, MDL identified 211 correctly (79.6%). Datacraft identified 152 correctly (57.4%).

  Datacraft and MDL with headers both classified 147 columns correctly. Both misclassified 31 columns. MDL correctly classified 82 columns that Datacraft misclassified. It misclassified five columns that Datacraft classified correctly. Decimal ranges and weighted choices accounted for 58 of the 77 additional correct predictions.

  MDL incorrectly selected a dictionary for two columns of integers, one of MAC addresses and one of text. It selected generic text for a weighted category. Each error changes which values a generator can produce.
][
  #sub[How the mix of cases affected the results]
  #tab((1fr,auto,auto,auto),(left,right,right,right),
    headingcell[Subset],headingcell[Datacraft],headingcell[No header],headingcell[Header],
    [Everyday],[107 of 149],[136 of 149],[144 of 149],
    [Tricky],[45 of 116],[75 of 116],[85 of 116],
    table.hline(stroke:0.5pt+gridline),
    [Synthetic],[139 of 219],[175 of 219],[191 of 219],
    [Public],[13 of 46],[36 of 46],[38 of 46])
  #note[Table 1.][The last two columns show how often MDL classified columns correctly. The first two rows group the 265 columns by difficulty and the last two group them by source.]

  MDL with headers improved on Datacraft by 29.1 percentage points. We drew 10,000 bootstrap samples, keeping everyday and tricky cases in separate groups. We sampled whole cases to keep related columns together.

  The middle 95% of the differences in accuracy ranged from +20.0 to +38.8 percentage points. This interval describes how the results varied with the mix of cases. It cannot predict performance on new sources.
]
#pagebreak()
#sec([4.1],[How much weight should a header have?])
We kept all values fixed and reduced the score by 10 bits for models that matched the header. This changed 18 of 300 predictions. Without headers, MDL classified ten latitudes and eight longitudes as decimal ranges. With headers, MDL identified all 18 correctly. The number of correct predictions for coordinates increased from 1 of 24 to 19 of 24.

We then tested the effect of a misleading header. We renamed all 46 decimal columns `long`, which the scorer interprets as longitude. The values and accepted labels stayed the same. We did not estimate how often misleading headers occur in ordinary exports.

If any decimal value lies outside the range for longitude, the scorer excludes longitude regardless of the header.
#v(3pt)
#sweep(data.sweep)
#note[Figure 3.][We tested eight score reductions. The horizontal axis gives each setting the same space. The two lines for decimals overlap through two bits. With the header `long`, MDL classified 41 columns as longitude. Only one of those columns had longitude as an accepted label, so the change caused 40 errors.]
#cols[
  #sub[Why two bits matter]
  Suppose the decimal and regional models fit the same range. Only the regional model matches the header. Let $h$ be the reduction for that match. The regional score equals the decimal score plus $2 - h$ bits.

At two bits, the scores are equal. The scorer selects `float_range` because it comes before `geo.long` in alphabetical order.

  At three bits, the regional model had the lower score. With the original headers, MDL made 229 correct predictions at each tested setting from three through forty bits. Ten bits gave no advantage. More observations cannot distinguish identical ranges.

  A test on new tables could check whether an adjacent longitude column helps identify latitude. Pairs of temperatures could show how often that rule causes errors #cite(8).
][
  #sub[When the scorer cannot represent a type]
  MDL never returned `none` for the 35 columns with that label. It returned 21 generic lists, seven integer ranges, six weighted dictionaries and one decimal range. One prediction matched an accepted alternative.

  #tab((1fr,auto,auto,auto),(left,right,right,right),
    headingcell[Method],headingcell[265],headingcell[35],headingcell[300],
    [Datacraft],[152],[1],[153],
    [MDL without headers],[211],[1],[212],
    [MDL with headers],[229],[1],[230],
    table.hline(stroke:0.5pt+gridline),
    [Random forest, synthetic],[200],[2],[202],
    [Random forest, five folds],[215],[22],[237])
  #note[Table 2.][The counts show how many predictions were correct for supported, unsupported and all columns. We used archived results for both random forests. The first experiment used separate synthetic data for training. In the second, each of five groups served as the test set in turn. The other four formed the training set.]

  Across 300 columns, the second forest made 237 correct predictions and MDL with headers made 230. Related cases in both sets could favor the forest.
]

#pagebreak()
#sec(5,[What can the generator copy from a profile?])
We tested whether a generator could produce useful records without copying names, even when the header gave no clue about them. We assumed that a trusted local application could copy values by mistake. The adapter received only the protected profile. Datacraft received the adapter’s specification and had no access to the original table.

#cols[
  #sub[How fieldinfer checks a field]
  The prototype reads flat records one row at a time. It ignores missing keys, nulls and empty strings. Each field needs at least one remaining value to qualify. All remaining values must match the UUID format, which uses hexadecimal digits and hyphens. One value in the wrong format disqualifies the field.

  The prototype assigns IDs to fields as they first appear. The protected profile lists the version, protection level, completeness flag and a description of each field. The optional explanation uses fixed codes. The profile excludes original keys and values. It also excludes any limits that a model fits to the data.
][
  #sub[How the adapter uses the profile]
  The adapter checks the version, field IDs and actions. For each approved field, it creates a generator for version 4 UUIDs with fixed settings. It skips fields with the action `withhold`, ignores annotations and rejects instructions that it does not support. If no field qualifies, the adapter returns an error.

  The type alone does not authorize the adapter to use a field. For example, the profile can specify `withhold` for a UUID. The prototype also withholds fields of unknown type. The prototype can prevent copying even when it cannot identify personal information.
]
#v(4pt)
#block(inset:(x:10pt,y:8pt),fill:rgb("#f3f7f7"),width:100%)[
 #small([Profile fields],color:teal) #h(10pt) `f1   uuid      generate` #h(9pt) `f2   unknown   withhold` #h(9pt) `f3   unknown   withhold`
 #v(3pt)
 #small([Datacraft spec],color:teal) #h(6pt) `{"f1": {"type": "uuid", "config": {"variant": 4}}}`
]
#sub[Which values did the specifications contain?]
We created three records. Each had an event UUID, a fictional name and an invalid Social Security number with a `000` prefix #cite(11). We ran the test with `full_name` as the header and repeated it with `col_7`.

We searched for the three names and three numbers in the original Datacraft specification, the protected profile and the specification that the adapter produced. In each run, Datacraft generated 10,000 rows from the adapter’s specification with seed 413.
#v(2pt)
#tab((1fr,1fr,1.08fr,1.02fr,1.13fr),(left,center,center,center,center),
  headingcell[Name header],headingcell[Strings in the\ original spec],headingcell[Strings in the\ protected output],headingcell[Fields in\ each row],headingcell[New UUIDs\ per run],
  [`full_name`],[6 of 6],[0 of 6],[1 of 3],[10,000 of 10,000],
  [`col_7`],[6 of 6],[0 of 6],[1 of 3],[10,000 of 10,000])
#note[Table 3.][Each row contained one version 4 UUID. All UUIDs differed from the originals and were unique within each run. We used the same seed twice, so the two runs were dependent.]
#cols[
  #sub[Which tests could still run?]
  The original specification contained all six strings, which confirmed that our search could detect them. We could test the format and uniqueness of the new IDs. The new records omitted the other two fields, including their names and distributions. A test that requires a customer name could no longer run.

  In a separate test, we put two UUID fields among five private fields. The output contained only `f2` and `f6`. All 20,000 IDs were distinct.
][
  #sub[What does the profile reveal?]
  The profile shows the number and order of fields and which fields matched the format. One change to a value can change the action from `generate` to `withhold`.

  We checked for direct copies of values. We did not establish differential privacy or estimate the risk of linking a new record to an original record. Both questions require a separate assessment #cite(10).
]
#pagebreak()
#sec(6,[Discussion and reproducibility])
#cols[
  #sub[How to interpret the scores]
  In the price example, we counted the fixed cost of the dictionary once. Each repetition reduced that cost per observation. In the coordinate example, the header determined which of two models had the lower score. An analyst can check each part of the score before approving a field for release.

  The scorer can return a generic list even when no model fits. Future studies should measure how often the scorer assigns a type and how often that type is correct. They should also measure the fraction of invalid records that the generator produces. We need separate data to choose when the scorer should return `none`.
][
  #sub[Limits of the evidence]
  The benchmark combines synthetic cases with small public samples. Columns from the same source can be related. Choosing which alternative labels to accept requires judgment. A correct label tells us little about how well generated records preserve precision, missing values or valid combinations of fields.

  A future study could reserve entire sources for testing. It could vary one part of the score at a time and test the generator on the same columns. The next step is to apply the disclosure policy to the MDL results. We can then measure which constraints the generated records satisfy.
]
#sub[Conclusion]
A dictionary can have the lowest score because it stores a few values that occur often. An analyst can use that result to identify a category. The generator still needs permission to copy the values in that category.
#sub[How we ran the experiments]
#block(above:3pt,below:8pt)[
  #set text(size:10.5pt)
  #set par(leading:0.47em,spacing:6pt)
  We ran Python 3.12.3 on Linux x86-64 and used UTC. We used the original scorer and the research code from Datacraft 0.14.0 at `a97e05c`. We installed the fieldinfer 0.1.0 library and adapter from `463ba7d`. We reran five rule-based methods and reproduced their archived totals. We used the archived results for random forests with 200 trees each. With seed 413, we drew 22 everyday cases and 40 tricky cases per bootstrap sample, with replacement within each group.

  We used six public sources, including #link("https://allisonhorst.github.io/palmerpenguins/")[Palmer Penguins], #link("https://doi.org/10.24432/C56S3T")[UCI Wine Quality] and #link("https://ourairports.com/data/")[OurAirports]. The other sources were the #link("https://www2.census.gov/geo/docs/reference/codes2020/national_state2020.txt")[US Census Bureau], #link("https://www.weather.gov/media/okx/Climate/CentralPark/nycnormals.pdf")[NOAA’s National Weather Service] and the #link("https://www.eia.gov/dnav/pet/hist/LeafHandler.ashx?f=m&n=pet&s=rwtc")[US Energy Information Administration].

  To repeat the analysis, you need the local file of sample columns. The distribution omits this file. The script `analyze.py` checks the SHA-256 digest of the sample file and writes the results to `results.json`. Typst uses these totals to draw all three figures without the original columns. We did not train or evaluate the systems that Section 2 describes.
]

#sub[References]
#let refentry(i,authors,title,pub,url) = block(above:6pt,below:6pt,grid(columns:(20pt,1fr),
  small("["+str(i)+"]",color:teal,weight:"bold",size:8.1pt),
  [#authors #link(url,text(fill:teal,title)) #pub]))
#block(above:2pt)[
  #set text(size:10.35pt)
  #set par(justify:false,leading:0.46em,spacing:5pt)
  #cols[
    #refentry(1,[J. Rissanen.],[Modeling by shortest data description.],[_Automatica_ 14(5), 465–471, 1978.],"https://doi.org/10.1016/0005-1098(78)90005-5")

    #refentry(2,[P. Grünwald.],[A tutorial introduction to the minimum description length principle.],[arXiv:math/0406077, 2004.],"https://arxiv.org/abs/math/0406077")

    #refentry(3,[V. Raman and J. M. Hellerstein.],[Potter’s Wheel: An interactive data cleaning system.],[_VLDB_, 381–390, 2001.],"https://www.vldb.org/conf/2001/P381.pdf")

    #refentry(4,[T. Ceritli, C. K. I. Williams and J. Geddes.],[ptype: Probabilistic type inference.],[_Data Mining and Knowledge Discovery_ 34, 870–904, 2020.],"https://doi.org/10.1007/s10618-020-00680-1")

    #refentry(5,[T. Ceritli and C. K. I. Williams.],[ptype-cat: Inferring the type and values of categorical variables.],[arXiv:2111.11956, 2021.],"https://arxiv.org/abs/2111.11956")

  ][
    #refentry(6,[S. Padhi et al.],[FlashProfile: A framework for synthesizing data profiles.],[_OOPSLA_, 2018.],"https://www.microsoft.com/en-us/research/publication/flashprofile-a-framework-for-synthesizing-data-profiles/")

    #refentry(7,[M. Hulsebos et al.],[Sherlock: A deep learning approach to semantic data type detection.],[_KDD_, 2019.],"https://doi.org/10.1145/3292500.3330993")

    #refentry(8,[D. Zhang et al.],[Sato: Contextual semantic type detection in tables.],[_Proceedings of the VLDB Endowment_ 13(11), 1835–1848, 2020.],"https://doi.org/10.14778/3407790.3407793")

    #refentry(9,[H. Ping, J. Stoyanovich and B. Howe.],[DataSynthesizer: Privacy-preserving synthetic datasets.],[_SSDBM_, 2017.],"https://doi.org/10.1145/3085504.3091117")

    #refentry(10,[S. Garfinkel et al.],[De-identifying government datasets: Techniques and governance.],[NIST SP 800-188, 2023.],"https://csrc.nist.gov/pubs/sp/800/188/final")
    #refentry(11,[US Social Security Administration.],[Invalid Social Security Numbers (SSNs).],[POMS RM 10201.035, 2011.],"https://secure.ssa.gov/apps10/poms.nsf/lnx/0110201035")
  ]
]
