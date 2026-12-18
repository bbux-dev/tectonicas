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
#set document(title: "Inferring data types from examples: Minimum description length and the role of field names", author:"fieldinfer project", keywords: ("minimum description length","type inference","test data","disclosure control"))
#set page(paper:"us-letter", margin:(x:55pt,top:64pt,bottom:60pt),
  header: context [
    #small([#text(weight:"bold",fill:teal)[FIELDINFER]  #h(5pt) · #h(5pt) DATA MANAGEMENT],size:8pt)
    #h(1fr)#small(if counter(page).get().first()==1 [RESEARCH PAPER  ·  DECEMBER 2026] else [DATA TYPES AND FIELD NAMES],size:8pt)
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
#let title = [Inferring data types from examples]
#block(above:0pt,below:9pt)[
  #text(size:30pt,weight:"bold",tracking:-0.34pt)[#title]\
  #text(size:19.5pt,fill:teal)[Minimum description length and the role of field names]
]
#small([fieldinfer project #h(6pt) · #h(6pt) Research study],size:9.5pt,weight:"medium")
#v(4pt)
#block(stroke:(left:2.3pt+teal),inset:(left:12pt,y:2pt),above:6pt,below:10pt)[
  #set text(size:10.5pt)
  #set par(leading:0.48em,spacing:0.68em)
  #small([ABSTRACT],weight:"medium",color:teal) #h(3pt)
  A value such as `42.15` could represent a temperature, a price, or a geographic coordinate. Its representation alone provides little evidence of its intended use. The other values in the same field, along with the field’s name, can help distinguish these possibilities.

  We propose a method for inferring data types from example records using the principle of minimum description length (MDL). The method considers primitive types, such as integers, floating-point numbers and strings, alongside structured types, such as dates, geographic coordinates and universally unique identifiers (UUIDs).

  For each candidate type, we estimate how many bits are needed to describe the type, its parameters and the observed values. The estimate includes the cost of encoding values that do not fit the proposed type. This provides a common unit of comparison across different types. We incorporate contextual evidence, such as field names, by adjusting the estimated cost.

  We evaluated the method on 300 columns from synthetic and public datasets. Among the 265 columns with supported types, our method correctly classified 86.4%, compared with 57.4% for Datacraft’s existing scoring method. Without field names, accuracy was 79.6%.

  The results suggest that the information needed to describe a field provides a useful measure of how well a proposed type explains its contents. They also reveal the limits of inference when different types can explain the same observations equally well.
]
#sec(1,[The problem])
#cols[
  Software tests are more useful when the test data resembles the data that a system encounters in production. A team testing an online store may need realistic order sizes, prices, product codes and customer addresses. Production records provide these examples, but they may contain sensitive information that the team cannot share.

  One solution is to generate new records that preserve the characteristics of the original data. To do this, we first need to understand what each field contains.

  Consider a field of five-digit numbers. They could represent quantities, postal codes or product identifiers. A number within the observed range may be a reasonable quantity but an invalid postal code. The field name, the format of the values and how often they occur can help distinguish these possibilities.

  Datacraft is an open-source Python library for generating synthetic data. Given example records, it can infer how to generate similar records.
][
  Datacraft uses rules and manually assigned weights to score each possible type. For example, decimal numbers between −90 and 90 could represent latitudes. Datacraft gives more weight to this interpretation as the number of observations increases. A store’s prices could meet the same conditions. If every price falls in that range, recording more sales could strengthen the case for latitude.

  Each time developers add a type, they must decide how its score compares with the scores for existing types. We use minimum description length (MDL) to compare these interpretations. For each type, we estimate how many bits we need to describe the values. We still choose how much weight to give a field name.

  Generating test records also raises a question about what information to keep. We can describe the format of a UUID without storing a single example. A list of customer names and their frequencies, however, includes the names themselves.
]
#sub[Two research questions]
#label[Q1.] How accurately can we infer the type of a field from its values? How much does the field name help?

#label[Q2.] How much information about the original records can we omit and still produce useful test records?

We compared MDL with Datacraft’s existing method for Q1. For Q2, we tested a separate prototype that shares a description of each field with Datacraft. This prototype recognizes UUIDs and does not use MDL.
#pagebreak()
#sec(2,[Prior work])
#cols[
  #sub[How do we compare models?]
  The principle of minimum description length gives us a way to compare explanations of the same observations #cite(1,2). We count the bits needed to describe each model. We then add the cost of describing the observations with that model. We prefer the model with the lowest total.

  Raman and Hellerstein used MDL in Potter’s Wheel to identify the structure of values in a column during data cleaning #cite(3). In our study, each model also defines which values Datacraft could generate. A range of prices, for example, allows prices that never appeared in the original records.

  #sub[Which values fit a type?]
  The probabilistic method ptype distinguishes values that fit a type from missing values and exceptions #cite(4). Its extension ptype-cat also identifies categories and their possible values #cite(5). FlashProfile describes strings that follow several different patterns #cite(6).

  We compare a fixed set of models. When a value does not fit a model, we include the cost of describing that value separately.
][
  #sub[How does context help?]
  Sherlock uses features of a column to infer what its values mean #cite(7). Sato also uses information from other columns in the same table #cite(8).

  We examined one source of context, the field name. We compared predictions for the same values with and without the name. We also tested what happens when the name suggests the wrong type.

  #sub[What information does Datacraft need?]
  DataSynthesizer can add noise to estimates of how often values occur. It then uses those estimates to generate synthetic records #cite(9).

  We studied a narrower question. Can we generate new identifiers if we keep only their format? We also checked whether the description that we gave Datacraft contained any of the original names or identification numbers. Section 5 describes the tests that we could still run with the new records.
]
#sec(3,[How we compare possible types])
Suppose an online store records three prices, 12.41, 12.46 and 12.54. We could describe them as a range from 12.41 to 12.54 in steps of one cent. This range allows 14 prices. We could also list the three prices and how often each occurred. We call this list a _dictionary_.

The range takes fewer bits to describe at first. A dictionary has an initial cost because we must list each distinct price. Once we have the list, we need only specify which of three entries occurred each time. Figure 1 shows how the choice changes as we observe the same prices again.
#import "plots.typ": prices, comparison, sweep
#v(9pt)
#prices(data.prices)
#note[Figure 1.][We repeated each price equally often. With six observations, the range cost 0.67 bits less than the dictionary. With nine observations, the dictionary cost 5.41 bits less than the range.]
The distinction matters for testing. The range allows a price of 12.50. The dictionary excludes it. Neither the observed prices nor their frequencies tell us whether the store permits that price.
#pagebreak()
#sec([3.1],[How we estimate the cost in bits])
For each field, we compare models that fit more than half of its values. A model specifies a type and any settings that we need to describe its values. For example, we estimate two parameters for a range, its lower and upper limits. We call a value that does not fit a model an _exception_.

We select the model with the lowest score. If no model qualifies, we return a generic list of values. For a model $M$ and $n$ observations, we use the following estimates. All logarithms use base 2.
#block(inset:(y:9pt,x:8pt),fill:rgb("#f3f7f7"),width:100%)[
  #set text(size:12.25pt)
  #set math.equation(numbering:"(1)")
  #align(center)[
    $ S(M) = F_M + k_M/2 log max(n, 2) + sum_(i in A_M) c_M(x_i) + E_M + p_M - h_M $
    $ E_M = log(n+1) + log binom(n,e) + sum_(i in B_M) 8 (op("len")(op("repr")(x_i)) + 1) $
  ]
]
#cols[
  #sub[The model and the values that fit]
  The first term, $F_M$, includes fixed costs such as listing the entries in a dictionary. The second term accounts for the $k_M$ parameters that we estimate from the data.

  The set $A_M$ contains the positions of the values that fit the model. We add the cost $c_M(x_i)$ of each such value. If a range allows $r$ equally likely values, each costs $log r$ bits. In a dictionary, a value that accounts for a fraction $q_i$ of the matches costs $-log q_i$ bits.

  #sub[Values that do not fit]
  The second equation gives the cost $E_M$ of recording the number of exceptions $e$, their positions $B_M$ and their values. For example, a date that appears among prices is an exception to the decimal range. For each exception, we count the characters in its Python representation, add one and multiply by eight.
][
  #sub[Geographic coordinates and field names]
  A regional model for latitude or longitude can use exactly the same limits as a decimal range. We add a penalty $p_M$ of two bits for the regional model. This favors the decimal range when we have no other evidence.

  If a word in the field name matches a type, we subtract $h_M$ bits from its score. For example, `store_latitude` favors latitude. We chose ten bits as the default adjustment and tested other settings in Section 4.1.

  A field name can affect only the models that qualify. For latitude, every floating-point value must lie between −90 and 90. A single value of 91.0 rules out latitude even if the field name contains `latitude`.
]
#sub[What the score means for the three prices]
With one observation of each price, the range costs $log 3 + 3 log 14 + log 4 = 15.01$ bits. The first term accounts for the two limits. The second describes the three prices. The last term records that there were no exceptions.

All three prices could also represent latitudes. At two decimal places, a model that covers all latitudes allows 18,001 values and costs 44.41 bits. A regional model that uses the observed limits costs 17.01 bits. The extra two bits distinguish that model from the decimal range.
#sub[Limits of the estimate]
We use these scores to rank models. The estimates omit the cost of recording the exact limits of a range. The adjustment for a field name can even make a score negative. To reconstruct the observations, we would need a complete encoding scheme. A score of 15 bits tells us how the range compares with the other models. It does not tell us how likely we are to have identified the correct type.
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
