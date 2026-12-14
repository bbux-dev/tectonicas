#let data = json("results.json")
#let ink = rgb("#162c3c")
#let muted = rgb("#485e6a")
#let teal = rgb("#006f6a")
#let orange = rgb("#ae471c")
#let gridline = rgb("#cdd8db")
#let pale = rgb("#eaf4f2")
#let sans = "Noto Sans"
#let small(body, size: 8.7pt, color: muted, weight: "regular") = text(font: sans, size: size, fill: color, weight: weight, body)
#let label(body) = small(body, size: 8.6pt, weight: "bold", color: teal)
#let rule() = line(length:100%,stroke:0.55pt + gridline)
#set document(title: "From column types to test data: Minimum description length and the decision to release", author:"fieldinfer project", keywords: ("minimum description length","type inference","test data","disclosure control"))
#set page(paper:"us-letter", margin:(x:55pt,top:64pt,bottom:60pt),
  header: context [
    #small([#text(weight:"bold",fill:teal)[FIELDINFER]  #h(5pt) / #h(5pt) DATA MANAGEMENT],size:8pt)
    #h(1fr)#small(if counter(page).get().first()==1 [RESEARCH PAPER  ·  DECEMBER 2026] else [COLUMN INFERENCE AND TEST DATA],size:8pt)
    #v(-4pt)#rule()
  ],
  footer: context [
    #rule()#v(-4pt)
    #small([Research manuscript #h(4pt) / #h(4pt) 13 December 2026],size:8pt)
    #h(1fr)#small([#counter(page).display("1") #h(3pt) / #h(3pt) #counter(page).final().first()],size:8pt)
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
  #text(size:19.5pt,fill:teal)[Minimum description length and the decision to release]
]
#small([fieldinfer project #h(6pt) / #h(6pt) Empirical systems study],size:9.5pt,weight:"medium")
#v(4pt)
#block(stroke:(left:2.3pt+teal),inset:(left:12pt,y:2pt),above:6pt,below:10pt)[
  #set text(size:11.4pt)
  #label[ABSTRACT] #h(3pt)
  A test-data generator can infer a column’s type correctly and still reproduce personal information. We study two decisions separately. The first ranks candidate generators by an approximate description length. The second controls which parts of a private analysis reach a generator. On 265 columns with supported target types, the ranker with header hints matched 229 accepted labels (86.4%), compared with 152 (57.4%) for Datacraft’s existing scorer. All 18 gains over the values-only ranker came from coordinates. Renaming decimal fields to “long” caused 40 errors in 46 trials. On 35 unsupported columns, the ranker never abstained. A separate UUID-only prototype withheld all six planted personal strings in a three-record test and generated 10,000 distinct, fresh identifiers. These results support testing inference accuracy and disclosure as separate outcomes.
]
#cols[
  #sec(1,[The problem])
  Consider a table of event identifiers, names and identification numbers. A generator can reproduce the syntax of an event identifier without seeing any particular identifier. To reproduce the exact frequencies of a list of names, it would have to retain the names or a way to recover them.

  Both solutions can fit their columns. Suppose a developer may generate fresh records but cannot publish a list of names or query the source table during generation. An uninformative header makes the problem harder for a sensitive-field detector.

  #sub[Two research questions]
  *Q1.* How much does a common score for ranges, formats and dictionaries improve column classification? Which gains depend on headers?

  *Q2.* Can a separate consumer generate useful test records when the profile exposes no source literals or arbitrary field names?

  For Q1 we rerun the Datacraft scoring experiment. For Q2 we test an installed Python library and a separate Datacraft adapter. The library recognizes universally unique identifiers (UUIDs) by their layout. It does not yet run the experimental ranker.
][
  #sec(2,[Prior work])
  Minimum description length (MDL) selects models by the cost of describing both the model and its observations #cite(1,2). Potter’s Wheel already used MDL to infer column structure for interactive data cleaning #cite(3). Here the candidates describe ways to generate new values. The choice between a dictionary and a range changes what a test can exercise.

  The probabilistic model ptype distinguishes ordinary values, missing entries and anomalies #cite(4). Its extension ptype-cat infers categorical variables and their possible values #cite(5). FlashProfile learns multiple string patterns #cite(6). Our scorer uses a fixed family of models, with explicit costs for exceptions.

  Sherlock learns semantic types from column features #cite(7). Sato adds table context #cite(8). We isolate the effect of a much smaller signal, a header token, by holding the column values fixed.

  DataSynthesizer separates data description and generation and uses noise to protect distributions #cite(9). Our narrower experiment tests which instructions a consumer may execute when literal reuse is forbidden. Section 5 measures the utility lost to that restriction.
]
#v(12pt)
#rule()
#v(1pt)
#let track(t,a,b,c) = grid(columns:(94pt,1fr,18pt,1fr,18pt,1fr),align:(left+horizon,center+horizon,center+horizon,center+horizon,center+horizon,center+horizon),
  label(t),small(a,color:ink,size:9.1pt),text(fill:teal)[→],small(b,color:ink,size:9.1pt),text(fill:teal)[→],small(c,color:ink,size:9.1pt))
#track([Q1  /  Ranking],[300 labeled columns],[Candidate costs],[Accepted label?])
#v(5pt)
#track([Q2  /  Release],[Fabricated records],[Protected profile],[Fresh UUIDs only?])
#v(2pt)
#rule()
#note[Study design.][The research scorer and the installed prototype are separate experiments. A correct label supplies evidence about a column. The consumer needs an explicit action before it can generate anything.]
#pagebreak()
#sec(3,[Scoring candidate generators])
A candidate model $M$ specifies a family of possible values. A range covers every tick between fitted bounds. A dictionary assigns probability to observed values. A UUID model describes a fixed layout. The research implementation scores each model on the same column of $n$ observations, then selects the smallest score. All logarithms below are base two.

#block(inset:(y:9pt,x:8pt),fill:rgb("#f3f7f7"),width:100%)[
  #set text(size:12.25pt)
  #set math.equation(numbering:"(1)")
  #align(center)[
    $ S(M) = F_M + k_M/2 log max(n, 2) + sum_(i in A_M) c_M(x_i) + E_M + p_M - h_M $
    $ E_M = log(n+1) + log binom(n,e) + sum_(i in B_M) 8 (op("len")(op("repr")(x_i)) + 1) $
  ]
]
#cols[
  #sub[Fit and exceptions]
  $F_M$ pays for fixed information such as a dictionary or alphabet. The next term penalizes $k_M$ fitted parameters. Each match in $A_M$ costs $c_M(x_i)$ bits. For a uniform range of $r$ ticks the cost is $log r$. For a dictionary entry of empirical frequency $q_i$ it is $-log q_i$.

  The $e$ exceptions in $B_M$ incur a charge for their number, positions and literal representations. A minority of malformed examples can therefore coexist with a winning format. The scorer generally requires a strict majority to fit a candidate. It falls back to a generic list when no model qualifies.
][
  #sub[Priors and interpretation]
  A regional coordinate model pays $p_M=2$ bits beyond a fitted decimal range. A recognized header earns a discount $h_M=10$ bits in the default experiment. A hint can only help an eligible model. Latitude remains ineligible for a column of values above 400.

  These are approximate costs. The penalty omits an explicit code for endpoints. The exception proxy counts characters in a Python representation, and a hint can make the total negative. A complete decodable code would require further design. Score differences express preference, without calibrated probabilities.
]
#sub[When three prices start to look like a menu]
The prices 12.41, 12.46 and 12.54 span 14 cent positions. With one occurrence of each, the fitted range costs $log 3 + 3 log 14 + log 4 = 15.01$ bits. The fixed global latitude model covers 18,001 ticks and costs 44.41 bits. The *regional* latitude model is much closer at 17.01 bits. Repeating the same three prices changes the competition again.
#v(3pt)
#import "plots.typ": prices, comparison, sweep
#prices(data.prices)
#note[Figure 1.][Total score for the price column as each price is repeated equally. Lower is better. At six observations the range still wins by 0.67 bits. At nine, the dictionary wins by 5.41 bits. The fitted bounds never change.]
The dictionary could emit three prices and the range fourteen. Repetition alone cannot establish that a business permits only the observed prices.

#pagebreak()
#sec(4,[Evaluation on 300 labeled columns])
The frozen evaluation set contains 150 everyday columns and 150 deliberately tricky ones. Of these, 251 were generated and 49 came from six public datasets. We compare each prediction with the set of acceptable answers fixed for that column. Eight columns allow alternatives. All columns have equal weight, regardless of the number of examples they contain.

A *supported* column has a primary label in the scorer’s vocabulary. We separate 265 supported columns from the 35 whose primary label is `none`. This distinction matters for a generator. A plausible answer on an unsupported column can still destroy information, such as a time-zone offset.

Datacraft selects the analyzer with the highest positive compatibility score. We mapped its generated specifications to the benchmark vocabulary. For MDL, we recorded the winning model directly, first without header hints and then with them. Neither evaluation gave credit for the quality of generated rows.
#v(3pt)
#comparison(data.subsets)
#note[Figure 2.][Share of supported columns with an accepted answer. The numbers at right show matches for Datacraft and MDL followed by the group size. The two methods agree on all 12 digit strings. The eight disjoint rows sum to 265 columns.]
#cols[
  #sub[Paired results]
  The header-aware ranker matched 229 of 265 labels (86.4%). Of these, 227 matched the primary label and two matched an accepted alternative. Datacraft matched 152 (57.4%). The values-only ranker already matched 211 (79.6%).

  Comparing Datacraft with header-aware MDL, both succeeded on 147 columns and both missed 31. MDL corrected 82 misses and introduced five, for a net gain of 77. Decimal ranges and weighted choices contributed 58 of the 77 net gains.

  Two regressions turned integer quantities into dictionaries. The same happened to a MAC address column and a text column. A weighted category became generic text. Such errors change which values a generator could emit.
][
  #sub[Composition and uncertainty]
  #tab((1fr,auto,auto,auto),(left,right,right,right),
    headingcell[Subset],headingcell[Base],headingcell[Values],headingcell[Header],
    [Everyday],[107/149],[136/149],[144/149],
    [Tricky],[45/116],[75/116],[85/116],
    table.hline(stroke:0.5pt+gridline),
    [Generated],[139/219],[175/219],[191/219],
    [Public],[13/46],[36/46],[38/46])
  #note[Table 1.][Accepted answers by difficulty and by origin. Each pair of rows partitions the same 265 columns.]

  We resampled whole cases within each difficulty group to preserve related columns. The middle 95% of 10,000 paired bootstrap differences ran from +20.0 to +38.8 percentage points around the observed +29.1. This describes sensitivity to the mix of cases in this benchmark. It gives no guarantee for new sources.
]
#pagebreak()
#sec([4.1],[How much should a field name count?])
With all values held fixed, enabling the 10-bit discount changed exactly 18 of 300 predictions. Ten latitudes and eight longitudes moved from decimal ranges to the correct coordinate axis. Coordinate recognition rose from 1 of 24 to 19 of 24.

To test the opposite failure, we replaced each of the 46 decimal-range headers with `long`, a token the scorer associates with longitude. We kept every value and every accepted label fixed. This deliberately adversarial substitution measures sensitivity. It does not estimate the frequency of misleading headers in ordinary exports.

A column containing a decimal outside the longitude bounds is ineligible for that model. The remaining columns test whether a header can override an equally good numerical explanation.
#v(3pt)
#sweep(data.sweep)
#note[Figure 3.][Accepted answers under eight header discounts. The horizontal axis lists the settings tested at equal spacing. The two decimal series overlap through two bits. Under the misleading header, 41 columns switch to longitude. One permits that alternative, leaving 40 newly incorrect answers.]
#cols[
  #sub[The two-bit boundary]
  For the same fitted tick range, the regional coordinate score minus the decimal score is $2 - h$ bits when only the coordinate matches the header. At two bits the models tie. The implementation breaks equal scores by label order, which favors `float_range` over `geo.long`.

  At three bits the preference reverses. Every tested setting from three to forty bits returned 229 accepted answers on supported columns with the original headers. A flat response cannot justify ten bits as an optimum. More observations do not resolve two identical fitted ranges.

  A useful next test would hold out entire tables and ask whether a neighboring coordinate resolves the choice. Decoy pairs of temperatures would test the cost of that extra context #cite(8).
][
  #sub[The cost of always answering]
  Among the 35 columns labeled `none`, MDL returned 21 generic lists, seven integer ranges, six weighted dictionaries and one decimal range. One answer was an allowed alternative. None was an explicit abstention.

  #tab((1fr,auto,auto,auto),(left,right,right,right),
    headingcell[Method],headingcell[265],headingcell[35],headingcell[300],
    [Datacraft],[152],[1],[153],
    [MDL, values],[211],[1],[212],
    [MDL, headers],[229],[1],[230],
    table.hline(stroke:0.5pt+gridline),
    [Forest, synthetic],[200],[2],[202],
    [Forest, five-fold],[215],[22],[237])
  #note[Table 2.][Accepted counts on supported, unsupported and all columns. Both forest results are archived. One trained on a separate synthetic set. The other trained on four folds of this corpus and predicted the fifth, rotating through all folds.]

  Across all 300, the five-fold random forest overtakes header-aware MDL. Related cases can cross folds, so the comparison does not establish a general winner.
]

#pagebreak()
#sec(5,[From a private analysis to a public profile])
The release experiment asks a different question. Can the adapter generate a useful field while the profile withholds all names, even under an uninformative header? We evaluate a narrow policy against accidental copying by a trusted local application. We assume the generator receives only the approved profile and has no other access to the source.

#cols[
  #sub[An explicit permission to generate]
  The prototype examines each flat field as it reads a row. At least one nonempty value must be present. Every such value must match a hyphenated hexadecimal UUID layout. Missing keys, nulls and empty strings add no evidence. A single conflicting value disqualifies the field.

  The engine assigns IDs in order of first appearance. The public profile contains a version, protection level, completeness flag and field descriptors. The optional explanation uses fixed reason codes. The original keys, values and fitted bounds stay inside the application.
][
  #sub[What the adapter can execute]
  The adapter validates the version, field IDs and actions. It constructs a new UUID version 4 generator from a fixed configuration for each approved field. It skips withheld fields, ignores annotations and rejects unsupported instructions. If nothing qualifies, it returns an explicit error.

  The design separates type evidence from permission. A column can have a convincing type and still be unsuitable for release. Conversely, a field whose type is unknown needs no sensitive-data classification for the policy to block reuse.
]
#v(4pt)
#block(inset:(x:10pt,y:8pt),fill:rgb("#f3f7f7"),width:100%)[
 #label[Profile fields] #h(10pt) `f1   uuid      generate` #h(9pt) `f2   unknown   withhold` #h(9pt) `f3   unknown   withhold`
 #v(3pt)
 #label[Datacraft spec] #h(6pt) `{"f1": {"type": "uuid", "config": {"variant": 4}}}`
]
#sub[Positive control and protected round trip]
We used three fabricated records, each containing an event UUID, an invented name and an invalid Social Security number with a `000` prefix #cite(11). We repeated the experiment after replacing `full_name` with `col_7`. We searched both the original Datacraft spec and the protected profile plus translated spec for the six planted strings. For each protected run we then asked Datacraft to generate 10,000 rows using seed 413.
#v(2pt)
#tab((1fr,1fr,1.08fr,1.02fr,1.13fr),(left,center,center,center,center),
  headingcell[Name header],headingcell[Original spec\ strings found],headingcell[Protected output\ strings found],headingcell[Fields\ generated],headingcell[Fresh UUIDs\ per run],
  [`full_name`],[6 / 6],[0 / 6],[1 / 3],[10,000 / 10,000],
  [`col_7`],[6 / 6],[0 / 6],[1 / 3],[10,000 / 10,000])
#note[Table 3.][Each generated row had exactly one field. Each identifier parsed as a version 4 UUID, differed from the inputs and was unique within its run. The repeated seed makes the two runs dependent.]
#cols[
  #sub[What this check establishes]
  The original lists provide a positive control for our literal search. The protected result retained the ability to test identifier syntax and uniqueness. It lost two of three fields, their names and their distributions. It cannot test a workflow that requires a customer name.

  A separate integration test placed two UUIDs among five private fields. The generated rows contained only `f2` and `f6`. All 20,000 identifiers were distinct.
][
  #sub[What remains observable]
  Field order, the number of fields, and whether a column passed a format check remain visible. A single changed value can turn `generate` into `withhold`. The profile therefore reveals information about the input even when it copies no literals.

  The experiment measures direct reuse. It supplies no differential privacy guarantee and no estimate of linkage risk. Those questions require a separate release assessment #cite(10).
]
#pagebreak()
#sec(6,[Discussion and reproducibility])
#cols[
  #sub[Where the method helps]
  A common score shows why models disagree. In the price example a dictionary gains when its fixed cost can be shared across repeated observations. In the coordinate example an apparently decisive result depends on a header. An analyst should see that distinction when reviewing a model privately.

  The result also exposes a weakness of the score. A generic text fallback is an answer even when the model family cannot express the input. Future evaluations should report the fraction of columns answered, accuracy among those answered and the rate of invalid generated records. A useful abstention rule must be chosen on separate data.
][
  #sub[Limits of the evidence]
  This corpus mixes crafted cases and small public excerpts. Columns from one source can be related. Label alternatives encode judgment, and an accepted label says little about whether generated data preserve precision, missingness or valid combinations across fields.

  A stronger comparison would hold out sources, vary only one scoring component at a time and assess generation on those same columns. The next experiment should connect the ranker to the release policy, then measure which inferred constraints survive generation.
]
#sub[Conclusion]
The strongest reason to keep ranking and release separate is the dictionary model. It can win precisely because it memorizes a small set of values. That result can help an analyst recognize a category, but the generator still needs permission to reproduce its members.
#sub[Reproduction record]
#block(above:3pt,below:8pt)[
  #set text(size:10.5pt)
  #set par(leading:0.47em,spacing:6pt)
  *Software.* Python 3.12.3 on Linux x86-64, UTC. Datacraft 0.14.0 at `a97e05c` supplies the original scorer and research code. The installed fieldinfer 0.1.0 core and adapter correspond to `463ba7d`. We reran five rule-based methods and matched their archived totals. Forest results use the original 200-tree experiments. Bootstrap sampling used seed 413 and drew 22 everyday and 40 tricky cases with replacement within their groups.

  *Data.* The six public sources are #link("https://allisonhorst.github.io/palmerpenguins/")[Palmer Penguins], #link("https://doi.org/10.24432/C56S3T")[UCI Wine Quality], #link("https://ourairports.com/data/")[OurAirports], the #link("https://www2.census.gov/geo/docs/reference/codes2020/national_state2020.txt")[US Census Bureau], #link("https://www.weather.gov/media/okx/Climate/CentralPark/nycnormals.pdf")[NOAA’s National Weather Service] and the #link("https://www.eia.gov/dnav/pet/hist/LeafHandler.ashx?f=m&n=pet&s=rwtc")[US Energy Information Administration]. The analysis script checks the frozen corpus digest before use. The accompanying aggregate file supports figure regeneration without the locally held source columns. The corpus itself is outside the distribution, so independent replication requires access to that file.

  *Analysis artifacts.* The script `analyze.py` produces `results.json`. The Typst manuscript reads that file to draw the three figures. The archive contributes the forest comparisons in Table 2. The study did not train or evaluate the published systems cited in Section 2.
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
