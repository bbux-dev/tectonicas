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
    #h(1fr)#small(if counter(page).get().first()==1 [RESEARCH PAPER  ·  DECEMBER 2026] else if counter(page).get().first() > 7 [HUMAN–AI COLLABORATION] else [DATA TYPES AND FIELD NAMES],size:8pt)
    #v(-4pt)#rule()
  ],
  footer: context [
    #rule()#v(-4pt)
    #small(if counter(page).get().first() > 7 [Disclosure addendum #h(4pt) · #h(4pt) 17 December 2026] else [Research manuscript #h(4pt) · #h(4pt) 13 December 2026],size:8pt)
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
  Datacraft uses rules and manually assigned weights to score each possible type. For example, decimal numbers between −90 and 90 could represent latitudes. Datacraft gives more weight to that interpretation as the sample grows. We tried three prices, 12.41, 12.46 and 12.54. When we used four copies of each price, the score for geographic coordinates rose from 0.25 to 0.51.

  Each time developers add a type, they must decide how its score compares with the scores for existing types. We use minimum description length (MDL) to compare these interpretations. We estimate how many bits we need to describe each type and the observed values. We still choose how much weight to give a field name.

  Generating test records also raises a question about what information to keep. We can describe the format of a UUID without storing a single example. To reproduce each customer name as often as it occurred, we would need to keep the names.
]
#sub[Two research questions]
#label[Q1.] How accurately can we infer the type of a field from its values? How much does the field name help?

#label[Q2.] How much information about the original records can we omit and still produce useful test records?

We compared MDL with Datacraft’s existing method for Q1. For Q2, we tested a separate prototype that shares a description of each field with Datacraft. This prototype recognizes UUIDs and does not use MDL.
#pagebreak()
#sec(2,[Prior work])
#cols[
  #sub[How do we compare models?]
  A model describes which values a field can contain and how often we expect them. To compare models using MDL, we count the bits needed to describe each model #cite(1,2). We then add the cost of describing the observations with that model. We prefer the model with the lowest total.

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
Consider the store’s three prices again, 12.41, 12.46 and 12.54. We could describe them as a range from 12.41 to 12.54 in steps of one cent. This range allows 14 prices. We could also list the three prices and how often each occurred. We call this list a _dictionary_.

With one observation of each price, the range costs fewer bits. A dictionary has an initial cost because we must list each distinct price. Once we have the list, we need only specify which of three entries occurred each time. Figure 1 shows how the choice changes as we observe the same prices again.
#import "plots.typ": prices, comparison, sweep
#v(9pt)
#prices(data.prices)
#note[Figure 1.][We repeated each price equally often. With six observations, the range cost 0.67 bits less than the dictionary. With nine observations, the dictionary cost 5.41 bits less than the range.]
The distinction matters for testing. The range allows a price of 12.50. The dictionary excludes it. Neither the observed prices nor their frequencies tell us whether the store permits that price.
#pagebreak()
#sec([3.1],[How we estimate the cost in bits])
For each field, we compare models that fit more than half of its values. A model specifies a type and any settings that we need to describe its values. For a range, the two parameters we estimate are its lower and upper limits. We call a value that does not fit a model an _exception_.

We select the model with the lowest score $S(M)$. If no model qualifies, we return a generic list of values. For a model $M$ and $n$ observations, we use the following estimates. All logarithms use base 2.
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
  The first term, $F_M$, includes fixed costs such as listing the entries in a dictionary. The second term accounts for the number of parameters $k_M$ that we estimate from the data.

  Each observation $x_i$ has a position $i$ in the field. The set $A_M$ lists the positions of values that fit the model. We add the cost $c_M(x_i)$ of each match. If a range allows $r$ equally likely values, each costs $log r$ bits. In a dictionary, a value that accounts for a fraction $q_i$ of the matches costs $-log q_i$ bits.

  #sub[Values that do not fit]
  Equation 2 gives the cost $E_M$ of recording the exceptions. We record how many there are ($e$), where they occur ($B_M$) and their values. For example, a date that appears among prices is an exception to the decimal range. For each exception, we count the characters in its Python representation, add one and multiply by eight.
][
  #sub[Geographic coordinates and field names]
  A regional model for latitude or longitude can use exactly the same limits as a decimal range. We add a penalty $p_M$ of two bits for the regional model. This favors the decimal range when we have no other evidence.

  If a word in the field name matches a type, we subtract $h_M$ bits from its score. For example, `store_latitude` favors latitude. We chose both the two-bit penalty and the default adjustment of ten bits by hand. Section 4.1 shows how the results varied when we changed the adjustment.

  A field name can affect only the models that qualify. For latitude, every floating-point value must lie between −90 and 90. A single value of 91.0 rules out latitude even if the field name contains `latitude`.
]
#sub[What the score means for the three prices]
With one observation of each price, the range costs $log 3 + 3 log 14 + log 4 = 15.01$ bits. The first term adds a penalty for fitting two parameters. The second describes the three prices. The last term records that there were no exceptions.

All three prices could also represent latitudes. At two decimal places, a model that covers all latitudes allows 18,001 values and costs 44.41 bits. A regional model that uses the observed limits costs 17.01 bits. The extra two bits distinguish that model from the decimal range.
#sub[Limits of the estimate]
We use these scores to rank models. We count the two parameters of a range but omit the cost of recording their exact values. The adjustment for a field name can even make a score negative. To reconstruct the observations, we would need a complete encoding scheme. The difference between 15.01 and 17.01 bits tells us which model we prefer. It does not tell us the probability that the type is correct.
#pagebreak()
#sec(4,[How accurately did we infer field types?])
We tested 300 columns. Each column contained the values of one field. We used 251 synthetic columns and 49 columns from six public datasets. Of the 300 columns, 150 represented everyday cases. The other 150 included challenges such as temperatures within the range of latitudes.

Before we ran either method, we assigned each column a primary label based on its meaning and format. For 265 columns, our method supported the primary type. We counted the other 35 columns separately. Their primary label, `none`, indicated that no available type preserved a necessary detail, such as a time zone offset.

Datacraft chose the type with the highest positive score. We converted its output to the labels we used for the 300 columns. For MDL, we chose the type with the lowest score, first without field names and then with them. Each column counted equally. For eight columns, we accepted more than one label.
#v(8pt)
#comparison(data.subsets)
#note[Figure 2.][The points show accuracy for each group. The numbers on the right give each method’s correct predictions and the total number of columns. Both methods identified all 12 columns of digit strings correctly.]
#cols[
  #sub[Where did the methods differ?]
  With field names, MDL correctly classified 229 of the 265 columns with supported types (86.4%). It matched the primary label for 227 and an alternative for two. Without field names, MDL classified 211 correctly (79.6%). Datacraft classified 152 correctly (57.4%).

  Datacraft and MDL with field names agreed on 147 correct predictions. Both missed 31 columns. MDL identified 82 columns that Datacraft missed.

  Datacraft correctly classified five columns that MDL missed. MDL chose a dictionary for two columns of integers, one of MAC addresses and one of text. It chose a generic list for a field that required a dictionary.

Overall, MDL made 77 more correct predictions. The difference was 38 for decimal ranges and 20 for dictionaries.
][
  #sub[How much did the sample matter?]
  #tab((1fr,auto,auto,auto),(left,right,right,right),
    headingcell[Subset],headingcell[Datacraft],headingcell[No name],headingcell[With name],
    [Everyday],[107 of 149],[136 of 149],[144 of 149],
    [Difficult],[45 of 116],[75 of 116],[85 of 116],
    table.hline(stroke:0.5pt+gridline),
    [Synthetic],[139 of 219],[175 of 219],[191 of 219],
    [Public],[13 of 46],[36 of 46],[38 of 46])
  #note[Table 1.][The last two columns show MDL results without and with field names. We grouped the same 265 columns first by difficulty and then by source.]

  On these 265 columns, MDL with field names exceeded Datacraft’s accuracy by 29.1 percentage points. Each case grouped related columns. We drew 10,000 bootstrap samples of whole cases to test how much the mix mattered. We sampled everyday and difficult cases separately.

  The middle 95% of the differences ranged from +20.0 to +38.8 percentage points. This interval describes variation within our sample. It cannot predict accuracy on new sources.
]
#pagebreak()
#sec([4.1],[How much does the field name help?])
Using field names changed 18 of the 300 predictions. All 18 changes corrected errors. Without names, MDL classified ten latitude fields and eight longitude fields as decimal ranges. With the ten-bit adjustment, the number of correct predictions for coordinates rose from 1 of 24 to 19 of 24.

We also tested what happens when a field name suggests the wrong type. We renamed all 46 fields with decimal ranges `long`, a word that we used as a clue for longitude. We kept the values and accepted labels unchanged. Any floating-point value outside the range from −180 to 180 ruled out longitude.

Figure 3 shows how accuracy changed as we varied the adjustment for a matching field name.
#v(5pt)
#sweep(data.sweep)
#note[Figure 3.][The horizontal axis gives equal space to the eight settings. The two lines for decimal ranges overlap through two bits. At ten bits, MDL classified 41 of the renamed fields as longitude. We accepted longitude as an alternative for only one of those fields, so the change caused 40 errors.]
#cols[
  #sub[Why did the prediction change?]
  Suppose a decimal range and a regional model for longitude have the same limits. Only longitude matches the field name. The regional model costs two extra bits, so an adjustment of two bits gives the models equal scores.

  To resolve a tie, we use alphabetical order. The label `float_range` comes before `geo.long`, so we select the decimal range. At three bits, the regional model has the lower score.

  With the original names, MDL correctly classified 229 of 265 supported columns at every setting that we tested from three to forty bits. Ten bits gave no advantage over three. We did not measure how often field names suggest the wrong type in practice.

  More observations cannot distinguish two models that assign the same cost to every value. Other fields in the same record may help #cite(8).
][
  #sub[What if the type is unsupported?]
  For the 35 columns with the primary label `none`, MDL returned 21 generic lists, seven integer ranges, six dictionaries and one decimal range. Only one prediction matched an accepted alternative.

  #tab((1fr,auto,auto,auto),(left,right,right,right),
    headingcell[Method],headingcell[265],headingcell[35],headingcell[300],
    [Datacraft],[152],[1],[153],
    [MDL without field names],[211],[1],[212],
    [MDL with field names],[229],[1],[230],
    table.hline(stroke:0.5pt+gridline),
    [Forest, synthetic data],[200],[2],[202],
    [Forest, five folds],[215],[22],[237])
  #note[Table 2.][Each row gives the number of correct predictions for the 265 supported columns, the other 35 and all 300. We included archived results for two random forests, which combine predictions from many decision trees. The first used separate synthetic data for training. For the second, each of five groups served as the test set in turn. The other four formed the training set.]

  The second forest classified 237 of 300 columns correctly, compared with 230 for MDL with field names. Related cases in the training and test sets may have helped the forest.
]
#pagebreak()
#sec(5,[What can we generate without the original values?])
Suppose we want to test whether each event in a store’s order history has a unique identifier. We need realistic identifiers but can omit customer names and identification numbers.

For Q2, we tested a separate Python prototype called fieldinfer. We assumed that a trusted application could copy sensitive values by mistake. In this test, fieldinfer read the original records. It produced a _profile_ that described each field without including the original field names or values.
#cols[
  #sub[What did we keep?]
  The prototype reads one record at a time. It accepts only records with no nested fields. It assigns identifiers such as `f1` in the order that fields first appear. It skips missing fields, nulls and empty strings.

  To qualify as a UUID, a field must have at least one remaining value. Every remaining value must follow the UUID pattern of hexadecimal digits and hyphens.

  The profile lists a type and an action for each field. The prototype assigns `withhold` to unknown types. It marks the profile as complete and sets protection to `full`. It omits any limits that we estimate from the data. Optional explanations use fixed codes.
][
  #sub[How did Datacraft use the profile?]
  An adapter converts the profile into instructions for Datacraft. We call these instructions a _specification_. The adapter checks the field identifiers and actions and requires a complete version 1 profile with `full` protection. It ignores annotations and rejects unsupported instructions.

  The adapter includes a field only if its type is `uuid` and its action is `generate`. It uses fixed settings for version 4 UUIDs. The action `withhold` excludes a field even if it contains UUIDs. If no field qualifies, the adapter returns an error.

  Only the first field below contained UUIDs, so Datacraft received instructions for that field alone.
]
#v(4pt)
#block(inset:(x:10pt,y:8pt),fill:rgb("#f3f7f7"),width:100%)[
 #small([Profile fields],color:teal) #h(10pt) `f1   uuid      generate` #h(9pt) `f2   unknown   withhold` #h(9pt) `f3   unknown   withhold`
 #v(3pt)
 #small([Datacraft specification],color:teal) #h(6pt) `{"f1": {"type": "uuid", "config": {"variant": 4}}}`
]
#sub[Did any names or identification numbers appear in the output?]
We created three records, each with an event UUID, a fictional name and an invalid Social Security number that began with `000` #cite(11). We called the name field `full_name`, then repeated the test with `col_7`.

First, we asked Datacraft to infer a specification directly from the records. We searched that specification for the three names and three numbers. We repeated the search on the profile and the adapter’s specification. In each run, Datacraft generated 10,000 records from the adapter’s specification with seed 413.
#v(2pt)
#tab((1fr,1fr,1.08fr,1.02fr,1.13fr),(left,center,center,center,center),
  headingcell[Field name],headingcell[Original\ specification],headingcell[Profile or adapter’s\ specification],headingcell[Fields per\ record],headingcell[New UUIDs\ per run],
  [`full_name`],[6 of 6],[0 of 6],[1 of 3],[10,000 of 10,000],
  [`col_7`],[6 of 6],[0 of 6],[1 of 3],[10,000 of 10,000])
#note[Table 3.][Only the original specification contained the three names and three numbers. Each new record contained one version 4 UUID. Both runs used the same seed, so they were dependent.]
#cols[
  #sub[Which tests could we run?]
  We could test the format and uniqueness of the UUIDs. All 10,000 UUIDs in each run differed from one another and from the originals. We could no longer test features that required names or their frequencies.

  In a separate test, we placed two UUID fields among five private fields. Datacraft produced only `f2` and `f6`. All 20,000 UUIDs were distinct.
][
  #sub[What could someone still learn?]
  The profile reveals the number and order of fields and which ones matched the UUID format. Changing one value can change the action from `generate` to `withhold`.

  We checked for direct copies. We did not establish differential privacy or estimate the risk of linking a new record to an original record #cite(10).
]
#pagebreak()
#sec(6,[Discussion and reproducibility])
#cols[
  #sub[What can we infer from the values?]
  As the same prices recurred, the cost of listing them once mattered less. We still needed the store’s pricing rules to decide whether to allow a new price.

  Could a nearby longitude field help us identify latitude? We could test that idea on new tables and check whether we mistake pairs of temperatures for coordinates.

  Our method returns a generic list when no model qualifies. With separate data, we could decide when to return `none`. We could then measure how often we assign a type and how often we get it right.
][
  #sub[What did the experiments leave open?]
  We used synthetic examples and small public samples. Related columns may share patterns. We chose which alternative labels to accept. We did not train or evaluate the systems in Section 2. A new study could reserve entire sources for testing and vary one part of the score at a time.

  A correct type alone tells us little about whether new records preserve precision, missing values or valid combinations of fields. We tested fieldinfer separately from MDL.

  We could next create profiles from MDL predictions, check which constraints the records satisfy and count how often Datacraft produces invalid records.
]
#sub[Conclusion]
Estimating the cost in bits gave us a common way to compare types. Field names corrected 18 errors where decimal ranges and coordinates fit the same values. The separate UUID test showed that we could preserve the format of an identifier without retaining its value.
#sub[How we ran the experiments]
#block(above:3pt,below:8pt)[
  #set text(size:10.5pt)
  #set par(leading:0.47em,spacing:6pt)
  We ran Python 3.12.3 on Linux x86-64 and used UTC. We used the existing method and the MDL implementation from Datacraft 0.14.0 at `a97e05c`. We installed the fieldinfer 0.1.0 library and adapter from `463ba7d`. We reran five rule-based methods and reproduced their archived totals. We used the archived results for random forests with 200 trees each.

  We set the seed to 413. For each bootstrap sample, we drew 22 everyday cases and 40 difficult cases with replacement within each group.

  Our six public sources included #link("https://allisonhorst.github.io/palmerpenguins/")[Palmer Penguins], #link("https://doi.org/10.24432/C56S3T")[UCI Wine Quality] and #link("https://ourairports.com/data/")[OurAirports]. The other sources were the #link("https://www2.census.gov/geo/docs/reference/codes2020/national_state2020.txt")[US Census Bureau], #link("https://www.weather.gov/media/okx/Climate/CentralPark/nycnormals.pdf")[NOAA’s National Weather Service] and the #link("https://www.eia.gov/dnav/pet/hist/LeafHandler.ashx?f=m&n=pet&s=rwtc")[US Energy Information Administration].

  Typst can redraw all three figures from the totals in `results.json` without the original records. To repeat the analysis, you also need the sample columns, which we excluded from the distribution. The script `analyze.py` checks the SHA-256 digest of the sample file and writes the results to `results.json`.
]

#sub[References]
#let refentry(i,authors,title,pub,url) = block(above:6pt,below:6pt,grid(columns:(20pt,1fr),
  small("["+str(i)+"]",color:teal,weight:"bold",size:8.1pt),
  [#authors #link(url,text(fill:teal,title)) #pub]))
#block(above:2pt)[
  #set text(size:10.35pt)
  #set par(justify:false,leading:0.44em,spacing:5pt)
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

#pagebreak()
#set text(size:11.1pt)
#set par(leading:0.54em,spacing:0.76em)
#label[ADDENDUM]
#heading(level:1)[Human–AI Collaboration and Intellectual Provenance]
#block(stroke:(left:2.3pt+teal),inset:(left:12pt,y:2pt),above:6pt,below:10pt)[
  The author questioned the weights that Datacraft used to rank field types. Claude proposed ranking field types by their cost in bits. Codex built a separate benchmark, investigated the results and drafted the paper. The author challenged the explanations and redirected the paper toward inference from values and context.
]
#sub[Where the ideas came from]
The author built Datacraft before using language models, according to the project conversations. On 12 December, the author questioned its hand-set weights and suggested a support vector machine but wanted a simpler option. Claude compared rules and trained classifiers with a method based on minimum description length (MDL).

MDL predates this work #cite(1,2). Potter’s Wheel had already applied it to the structure of column values #cite(3). In the records that Codex reviewed, Claude’s Datacraft experiment (`4297c1b`) first combined MDL with an adjustment for field names. The record cannot establish who first conceived the combination or whether others had used it elsewhere.
#cols[
  #sub[How the comparison changed]
  Claude wrote the experimental scoring methods and their first test cases. The author requested test data from a different agent. Claude instructed Codex to label columns without reading or running the scoring code.

  Codex selected public data, wrote Python code to generate synthetic examples and assigned labels to 300 columns. Claude then ran the comparison on those columns (`4192ea4`). The agents worked separately, but Claude supplied the list of possible labels and suggested difficult cases.

  The author also asked about boosted trees. Codex tested them. They did not change the recommendation in the original research report.

  #sub[How the argument changed]
  The author asked when more observations of prices would favor latitude. Codex distinguished a change in the range of values from repetition within a fixed range. Figure 1 shows the effect of repetition.
][
  Codex found that all 18 corrections from using field names involved coordinates. It then tried the misleading name `long`. The 40 resulting errors limited the claim that field names help. The evidence supports that claim for the original names in this sample.

  The author raised the risk of copying names and Social Security numbers into test data. Codex separated identifying a field from deciding what to retain. It implemented the UUID test in Section 5 independently of the MDL experiment.

  #sub[Who wrote the paper?]
  The author requested a paper, related work and figures. Codex wrote the first manuscript (`22f6ed1`). The author objected to opening with the risk of copying names and asked Codex to explain type inference first.

  Codex drafted the approved abstract and expanded the author’s notes into the store example. At the author’s request, it introduced Datacraft earlier and revised the remaining sections. Codex reviewed the wording in separate sessions.
]
#sub[How Codex selected related work]
At the author’s request, Codex searched for studies of column types, data profiling and synthetic records. It selected work that addressed specific questions, such as how ptype treats exceptions #cite(4) and how Sato uses neighboring columns #cite(8). Codex compared published methods with the code. It did not evaluate those systems on the benchmark.
#sub[Tools and dates of use]
#block(above:4pt)[
  #set text(size:10.4pt)
  #set par(leading:0.48em)
  Local records list Anthropic Claude Code 2.1.337 (`claude-fable-5-2`) on 12–13 December 2026. OpenAI Codex sessions list `gpt-6.2-sol` on 12–13 December and `gpt-6.3-astra` on 13, 16 and 17 December. Dates use Pacific time. Session labels do not uniquely identify the underlying model weights. The agents used web search, Python, Git and Typst. The author supplied the disclosure questions and scale. On 17 December, Codex assessed its own contributions and drafted this addendum.
]

#pagebreak()
#set text(size:11.35pt)
#set par(leading:0.56em,spacing:0.78em)
#sec([A.1],[Contribution matrix])
#block(above:2pt,below:8pt)[
  #set text(size:10.5pt)
  #set par(leading:0.48em)
  Table 4 adapts CRediT roles such as conceptualization, methodology, formal analysis, validation and writing #cite(12). It follows Weaver’s AID framework in describing AI use at each stage #cite(13). The LLM column combines the work of the large language models listed on page 8. The ratings describe the documented work. Only the human author can accept responsibility for the paper.
]
#let matrix(rows) = {
  set text(font:sans,size:8.8pt,hyphenate:false)
  set par(justify:false,leading:0.38em)
  table(columns:(115pt,72pt,68pt,1fr),align:left+horizon,inset:(x:4pt,y:2.55pt),stroke:none,
    fill:(x,y)=> if y==0 {pale} else if calc.even(y) {rgb("#f4f7f8")},
    table.hline(stroke:0.8pt+teal),
    headingcell[Activity],headingcell[Human],headingcell[LLM],headingcell[Description of contribution],
    ..rows.flatten(),table.hline(stroke:0.65pt+muted))
}
#matrix((
  ([Original idea],[Lead],[Supporting],[The author questioned the hand-set weights. Claude compared alternatives for the same task.]),
  ([Application of MDL],[Undetermined],[Lead],[The first recorded proposal to use MDL with field names came from Claude.]),
  ([Research questions],[Lead],[Supporting],[The author asked about inference and sensitive values. Codex framed Q1 and Q2.]),
  ([Hypothesis development],[Supporting],[Lead],[Claude proposed that the cost in bits could rank types. The author asked when the ranking would change.]),
  ([Conceptual framework],[Supporting],[Lead],[Claude combined MDL with field names. Codex separated inference from permission to copy.]),
  ([Literature discovery],[Supporting],[Lead],[The author requested related work. Codex searched for studies on inference and synthetic data.]),
  ([Literature evaluation],[Undetermined],[Lead],[Codex compared the inputs, aims and limitations of the published methods.]),
  ([Synthesis of prior work],[Undetermined],[Lead],[Codex related earlier uses of MDL and table context to the choices in Sections 2 and 3.]),
  ([Argument development],[Supporting],[Lead],[The author challenged the explanation of cost. Codex analyzed prices and coordinates.]),
  ([Counterarguments],[Supporting],[Lead],[The author questioned the effect of sample size. Codex tested the misleading name `long`.]),
  ([Research methodology],[Supporting],[Lead],[The author requested a separate test set. Claude and Codex designed most comparisons.]),
  ([Data collection],[Supporting],[Lead],[The author requested a second agent. Codex assembled 49 public and 251 synthetic columns.]),
  ([Data curation],[Undetermined],[Lead],[Claude specified the label choices. Codex assigned primary and alternative labels.]),
  ([Software],[Supporting],[Lead],[The author specified a Python library. Claude and Codex wrote the experimental code and tests.]),
  ([Privacy and testing],[Equal],[Equal],[The author raised the risk of copying sensitive values. Codex designed the test with two field names.]),
  ([Data analysis],[Supporting],[Lead],[The author suggested additional comparisons. Codex calculated paired results and bootstrap intervals.]),
  ([Interpretation of findings],[Supporting],[Lead],[The author questioned the price example. Codex traced the gains from field names to coordinates.]),
  ([Development of conclusions],[Undetermined],[Lead],[Codex limited the claims to the benchmark and to the separate test of direct copying.]),
  ([Paper organization],[Supporting],[Lead],[The author asked Codex to introduce Datacraft early. Codex arranged the sections around two questions.]),
  ([Original prose composition],[Supporting],[Lead],[The author supplied notes and sample wording. Codex drafted the manuscript and captions.]),
  ([Editing and revision],[Equal],[Equal],[The author critiqued drafts and set the reading level. Codex rewrote and reviewed the text.]),
  ([Visualization],[Supporting],[Lead],[The author requested visual explanations. Codex selected comparisons and drew three figures.]),
  ([Citation verification],[Undetermined],[Lead],[Codex consulted publications and checked the four sources for this disclosure.]),
  ([Factual verification],[Undetermined],[Lead],[Codex checked code, reran five methods and compared counts with archived results.]),
  ([Final approval],[Undetermined],[N/A],[The author approved the abstract. The record contains no approval of the complete paper.]),
))
#note[Table 4.][Lead means primary work, Supporting means assistance and Equal means substantial shared work. NISO lists these optional terms outside the formal standard #cite(12). The author added Exclusive for sole work, None for no involvement, Undetermined for incomplete evidence and N/A for an inapplicable role. The ratings may omit undocumented work.]

#pagebreak()
#sec([A.2],[How much of the work did the models do?])
#block(stroke:(left:2.3pt+teal),inset:(left:12pt,y:2pt),above:6pt,below:10pt)[
  Codex rated the work #text(weight:"bold")[Level 5 (AI led)]. The author identified the problem and challenged the drafts. Claude proposed the scoring method. Claude and Codex designed most comparisons and interpreted the results. Codex wrote the paper. The work on sensitive data fits Level 4. The author identified the risk of copying names, and Codex showed which tests could still run without them.
]
The author supplied this proposed scale for the disclosure. The scale describes the division of work and does not measure scholarly quality. The scale and expanded matrix extend the cited guidance for this paper alone. Neither is an established standard. This disclosure implies no endorsement by the cited organizations.
#v(3pt)
#tab((40pt,108pt,1fr),(center,left,left),
  headingcell[Level],headingcell[Classification],headingcell[Who developed the work?],
  [0],[Human authored],[The author worked without generative AI.],
  [1],[AI edited],[AI helped with grammar, clarity or presentation.],
  [2],[AI assisted],[AI helped with research, brainstorming or critique.],
  [3],[AI drafted],[The author developed the ideas and directed AI drafting.],
  [4],[Collaborative],[The author and AI developed substantive ideas together.],
  [#text(fill:teal,weight:"bold")[5]],[#text(fill:teal,weight:"bold")[AI led]],[AI developed the main arguments under human direction.],
  [6],[AI generated],[AI did almost all the intellectual work and writing.])
#v(5pt)
#cols[
  #sub[Automation varied by task]
  Codex assessed each task separately using Rochester’s guidance #cite(14). Automation was low for revising passages and moderate for drafting sections from the author’s feedback. It was high for writing and running the analysis code and creating the benchmark. Python produced the synthetic values from rules and fixed seeds.

  #sub[What the records establish]
  Codex reviewed local conversations, two saved prompts, the research report, specifications, code and Git revisions through `1a34f9d`. The repository includes the manuscript, figures, totals and analysis script. The transcripts, prompts, working notes and sample columns remain local. Readers can redraw the figures without those files.

  The records show the order of proposals. They cannot establish every earlier idea, offline check or influence on a later draft. Different model runs may produce different labels or explanations.
][
  #sub[Verification and responsibility]
  Mirończuk distinguishes reporting the use of AI from the ability to explain and defend a claim #cite(15). The author is responsible for the accuracy, reasoning, interpretation and final approval of any submitted version. The author must be able to explain the ten-bit adjustment and justify comparing 265 columns separately from the 35 with unsupported types.

  Codex reproduced the five rule-based results and checked the UUID output. It used archived counts for the random forests in the paper. Rerunning the code cannot establish whether the labels are appropriate or whether the findings extend to new sources.

  The records show that the author approved the abstract. They do not establish independent human verification of every source or assumption, or final approval of the paper and this disclosure.
]
#sub[References (continued)]
#block(above:2pt)[
  #set text(size:10.35pt)
  #set par(justify:false,leading:0.44em,spacing:5pt)
  #cols[
    #refentry(12,[NISO.],[CRediT, Contributor Roles Taxonomy.],[ANSI/NISO Z39.104-2022, 2022. #link("https://credit.niso.org/implementing-credit/",text(fill:teal)[How to implement CRediT.])],"https://www.niso.org/publications/z39104-2022-credit")
    #refentry(13,[K. D. Weaver.],[The Artificial Intelligence Disclosure (AID) Framework: An introduction.],[_College & Research Libraries News_ 85(10), 407–411, 2024. #link("https://subjectguides.uwaterloo.ca/AIDframework",text(fill:teal)[Waterloo guide.])],"https://doi.org/10.5860/crln.85.10.407")
  ][
    #refentry(14,[University of Rochester.],[Guidelines for Transparency of GenAI Use in Research.],[Version of 12 March 2026.],"https://www.rochester.edu/faculty/senate/assets/pdf/guidelines-for-transparency-of-genai-use-in-research_ai-council-march-12-2026.pdf")
    #refentry(15,[M. Mirończuk.],[When disclosure rules are not enough: authorial warrant and judgment in AI-supported scholarship.],[_Ethics and Information Technology_ 28, article 54, 2026.],"https://doi.org/10.1007/s10676-026-09928-8")
  ]
]
