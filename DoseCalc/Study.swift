import SwiftUI

struct StudyHome: View {
    let lang: Lang
    @AppStorage("attempts") var attempts = 0
    @AppStorage("hits") var hits = 0
    @AppStorage("reviews") var reviews = 0
    @AppStorage("recent") var recent = ""
    @AppStorage("theme") var theme = 0
    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(alignment: .leading, spacing: 12) {
                        Label(lang.t("Ma progression","My progress"), systemImage: "chart.bar.fill").font(.headline)
                        Text("\(hits) / \(attempts)").font(.largeTitle.bold().monospacedDigit())
                        ProgressView(value: Double(hits), total: Double(max(1,attempts))).tint(.mint)
                        Text(lang.t("Bonnes réponses • ","Correct answers • ") + "\(reviews) " + lang.t("révisions","reviews")).font(.subheadline)
                    }.padding(.vertical,12).foregroundColor(.white)
                }.listRowBackground(LinearGradient(colors: [.indigo,Color(red:0.16,green:0.2,blue:0.48)],startPoint:.topLeading,endPoint:.bottomTrailing))
                Section(lang.t("Entraînement","Practice")) {
                    ForEach(0..<3,id: \.self) { i in
                        NavigationLink {
                            Practice(lang:lang,mode:i)
                        } label: {
                            Label([lang.t("Cartes mémoire","Flashcards"),lang.t("Examen • 10 questions","Exam • 10 questions"),lang.t("Exercices de calcul","Calculation drills")][i],systemImage:["rectangle.stack.fill","checklist","plus.forwardslash.minus"][i]).padding(.vertical,5)
                        }
                    }
                    NavigationLink { Placements(lang:lang) } label: { Label(lang.t("Mes stages","Placements"),systemImage:"cross.case.fill") }
                }
                Section(lang.t("Références","References")) {
                    NavigationLink { Handbook(lang:lang) } label: { Label(lang.t("Signes vitaux et analyses","Vitals and labs"),systemImage:"waveform.path.ecg") }
                    NavigationLink { Pairs(lang:lang) } label: { Label(lang.t("Interactions","Interactions"),systemImage:"pills.fill") }
                }
                if !recent.isEmpty {
                    Section(lang.t("Consultés récemment","Recently viewed")) {
                        ForEach(recent.split(separator:",").map(String.init),id:\.self) { key in
                            if let d = DrugLibrary.all.first(where: {$0.id == key}) {
                                NavigationLink(d.name.text(lang)) { DrugDetailView(drug:d,lang:lang) }
                            }
                        }
                    }
                }
                Picker(lang.t("Apparence","Appearance"),selection:$theme) {
                    Text(lang.t("Système","System")).tag(0)
                    Text(lang.t("Clair","Light")).tag(1)
                    Text(lang.t("Sombre","Dark")).tag(2)
                }
            }.navigationTitle(lang.t("Étude","Study")).toolbar { ToolbarItem(placement:.navigationBarTrailing) { LangPicker() } }
        }
    }
}

struct Practice: View {
    let lang: Lang
    let mode: Int
    @State private var deck = Array(DrugLibrary.all.shuffled().prefix(10))
    @State private var index = 0
    @State private var points = 0
    @State private var flipped = false
    @State private var answer = ""
    @State private var choices = [String]()
    @State private var entry = ""
    @State private var problem = ""
    @State private var working = ""
    @State private var target = 0.0
    @AppStorage("attempts") var attempts = 0
    @AppStorage("hits") var hits = 0
    @AppStorage("reviews") var reviews = 0
    private func field(_ d: Drug) -> String {
        switch index % 3 {
        case 0: return d.drugClass.text(lang)
        case 1: return d.why.items(lang).joined(separator:", ")
        default: return d.sideEffects.items(lang).joined(separator:", ")
        }
    }
    private func prepare() {
        answer = ""; flipped = false; entry = ""
        guard index < deck.count else { return }
        let right = deck[index].drugClass.text(lang)
        let distractors = Set(DrugLibrary.all.map{$0.drugClass.text(lang)}).subtracting([right])
        choices = ([right] + Array(distractors.shuffled().prefix(3))).shuffled()
        let a = Int.random(in:2...9), b = Int.random(in:2...6)
        switch index % 4 {
        case 0:
            problem = "\(a*25) mg • 50 mg / " + lang.t("comprimé","tablet") + lang.t(" → combien de comprimés ?"," → how many tablets?")
            target = Double(a)/2; working = "\(a*25) ÷ 50"
        case 1:
            problem = "\(a*5) kg × \(b) mg/kg → mg"; target = Double(a*5*b); working = "\(a*5) × \(b)"
        case 2:
            problem = "\(a*b*10) mL / \(b) h → mL/h"; target = Double(a*10); working = "\(a*b*10) ÷ \(b)"
        default:
            problem = "\(a*b) mg • \(b) mg / 5 mL → mL"; target = Double(a*5); working = "\(a*b) ÷ \(b) × 5"
        }
    }
    private func record(_ ok: Bool) {
        guard answer.isEmpty else {return}
        attempts += 1
        if ok { hits += 1; points += 1 }
        answer = ok ? lang.t("Exact","Correct") : lang.t("À revoir","Review")
        hideKeyboard()
    }
    var body: some View {
        ScrollView {
            VStack(spacing:20) {
                ProgressView(value:Double(index),total:10)
                if index < deck.count {
                    let d = deck[index]
                    Text("\(index+1) / 10").font(.headline)
                    if mode == 0 {
                        Text([lang.t("Classe","Class"),lang.t("Indication","Purpose"),lang.t("Effets secondaires","Side effects")][index%3])
                        Button {
                            withAnimation(.easeInOut(duration:0.32)) { flipped.toggle() }
                        } label: {
                            VStack(spacing:18) {
                                Image(systemName:d.category.icon).font(.largeTitle)
                                Text(flipped ? field(d) : d.name.text(lang)).font(.title2.bold())
                                Text(lang.t("Toucher pour retourner","Tap to flip")).font(.footnote)
                            }.padding().frame(maxWidth:.infinity,minHeight:270).foregroundColor(.white)
                            .background(flipped ? Color.teal : Color.indigo,in:RoundedRectangle(cornerRadius:26))
                            .scaleEffect(x: flipped ? -1 : 1, y: 1)
                        }.rotation3DEffect(.degrees(flipped ? 180 : 0),axis:(x:0,y:1,z:0))
                    } else if mode == 1 {
                        Text(lang.t("Quelle est la classe de ","What is the class of ") + d.name.text(lang) + " ?").font(.title2.bold())
                        ForEach(choices,id:\.self) { option in
                            Button {record(option == d.drugClass.text(lang))} label: {
                                Text(option).frame(maxWidth:.infinity).padding(8)
                            }.buttonStyle(.bordered).disabled(!answer.isEmpty)
                        }
                        if !answer.isEmpty {
                            Text(d.drugClass.text(lang)).bold()
                            Text(lang.t("Indication • ","Use • ") + d.why.items(lang).joined(separator:", "))
                            Text(d.watch.items(lang).joined(separator:"\n"))
                        }
                    } else {
                        Text(problem).font(.title2.bold())
                        TextField(lang.t("Réponse","Answer"),text:$entry).keyboardType(.decimalPad).textFieldStyle(.roundedBorder).disabled(!answer.isEmpty)
                        if let n = Double(entry.replacingOccurrences(of:",",with:".")), n.isFinite, answer.isEmpty {
                            Button(lang.t("Vérifier","Check")) { record(abs(n-target)<0.000001) }.buttonStyle(.borderedProminent)
                        }
                        if !answer.isEmpty { Text(working + " = " + String(target)).font(.headline) }
                    }
                    if !answer.isEmpty { Text(answer).font(.headline) }
                    if flipped || !answer.isEmpty {
                        Button(lang.t("Suivant","Next")) {
                            if mode == 0 {reviews += 1}
                            index += 1; prepare()
                        }.buttonStyle(.borderedProminent)
                    }
                } else {
                    Text(mode == 0 ? lang.t("Révision terminée","Review complete") : "\(points) / 10").font(.largeTitle.bold())
                    Button(lang.t("Recommencer","Restart")) { deck = Array(DrugLibrary.all.shuffled().prefix(10)); index = 0; points = 0; prepare() }
                }
                Text(lang.t("Exercices fictifs • Étude seulement","Fictional exercises • Study only")).font(.footnote).foregroundStyle(.secondary)
            }.padding()
        }.onAppear { prepare() }.scrollDismissesKeyboard(.immediately)
    }
}

struct Placements: View {
    let lang:Lang
    @AppStorage("stageNumbers") var numbers = "1"
    @AppStorage("stageCounter") var counter = 1
    var body: some View {
        List {
            Text(lang.t("Listes numérotées sans renseignements sur les patients.","Numbered lists without patient details.")).font(.footnote)
            ForEach(numbers.split(separator:",").map(String.init),id:\.self) { n in
                NavigationLink(lang.t("Stage ","Placement ")+n) { PlacementList(lang:lang,n:n) }
                    .swipeActions {
                        Button(role:.destructive) {
                            numbers = numbers.split(separator:",").map(String.init).filter{$0 != n}.joined(separator:",")
                            UserDefaults.standard.removeObject(forKey:"placement-"+n)
                        } label: { Image(systemName:"trash") }
                    }
            }
            Button(lang.t("Ajouter un stage","Add placement")) {
                counter += 1
                numbers += (numbers.isEmpty ? "" : ",") + String(counter)
            }
        }.navigationTitle(lang.t("Stages","Placements"))
    }
}
struct PlacementList: View {
    let lang:Lang
    let n:String
    @AppStorage var list:String
    @State private var search = ""
    @State private var editing = false
    init(lang:Lang,n:String) {
        self.lang = lang; self.n = n
        _list = AppStorage(wrappedValue:"","placement-"+n)
    }
    var body: some View {
        let ids = Set(list.split(separator:",").map(String.init))
        List {
            Button(editing ? lang.t("Terminer","Done") : lang.t("Ajouter ou retirer","Add or remove")) { editing.toggle(); search = "" }
            ForEach(DrugLibrary.search(DrugLibrary.all,query:search).filter{ editing || ids.contains($0.id) }) { d in
                if editing {
                    Button {
                        var copy = ids
                        if !copy.insert(d.id).inserted {copy.remove(d.id)}
                        list = copy.sorted().joined(separator:",")
                    } label: { Label(d.name.text(lang),systemImage:ids.contains(d.id) ? "checkmark.circle.fill" : "circle") }
                } else {
                    NavigationLink(d.name.text(lang)) { DrugDetailView(drug:d,lang:lang) }
                }
            }
        }.searchable(text:$search).navigationTitle(lang.t("Stage ","Placement ")+n)
    }
}

struct Handbook: View {
    let lang:Lang
    func item(_ title:String,_ value:String,_ note:String) -> some View {
        VStack(alignment:.leading,spacing:6) {
            Text(title).font(.headline)
            Text(value).font(.title3.bold()).foregroundStyle(.indigo)
            Text(note).font(.subheadline)
        }.padding(.vertical,5)
    }
    var body: some View {
        List {
            Text(lang.t("Exemples adultes au repos. Utiliser les intervalles du laboratoire et le contexte clinique. Aucun seuil de traitement.","Resting adult examples. Use local lab intervals and clinical context. No treatment thresholds."))
            Section(lang.t("Signes vitaux","Vital signs")) {
                item(lang.t("Pouls","Pulse"),"60–100 /min",lang.t("Rythme, amplitude, symptômes","Rhythm, strength, symptoms"))
                item(lang.t("Respiration","Breathing"),"12–18 /min",lang.t("Effort, profondeur, conscience","Effort, depth, alertness"))
                item(lang.t("Tension artérielle","Blood pressure"),"90/60–120/80 mmHg",lang.t("Position, brassard et tendance","Position, cuff fit and trend"))
                item(lang.t("Température","Temperature"),"36.5–37.3 °C",lang.t("Site de mesure et frissons","Measurement site and chills"))
            }
            Section(lang.t("Analyses","Laboratory")) {
                item("Potassium","3.5–5.0 mmol/L",lang.t("Un écart peut perturber le rythme cardiaque.","Abnormal levels can disrupt heart rhythm."))
                item(lang.t("RIN sans anticoagulant","INR without anticoagulation"),"0.8–1.1",lang.t("Coagulation. Cible individualisée sous warfarine.","Clotting. Warfarin targets are individualized."))
                item(lang.t("Créatinine","Creatinine"),"♀ 44–97 • ♂ 62–115 µmol/L",lang.t("Fonction rénale. Comparer au niveau de base et au DFGe.","Kidney function. Compare baseline and eGFR."))
                item(lang.t("Hémoglobine","Hemoglobin"),"♀ 120–160 • ♂ 138–172 g/L",lang.t("Transport d’oxygène. Une baisse peut évoquer une anémie.","Oxygen transport. A low result can suggest anemia."))
            }
            Link("MedlinePlus • Vital signs",destination:URL(string:"https://medlineplus.gov/ency/article/002341.htm")!)
            Link("MedlinePlus • Lab tests",destination:URL(string:"https://medlineplus.gov/lab-tests/")!)
        }.navigationTitle(lang.t("Repères","Reference"))
    }
}
struct Pairs: View {
    let lang:Lang
    @State private var q = ""
    var body: some View {
        let rows = [
            ["Warfarin / Warfarine + Ibuprofen / Ibuprofène",lang.t("Risque accru de saignement.","Increased bleeding risk."),"https://www.nhs.uk/medicines/warfarin/"],
            ["Ramipril + Spironolactone",lang.t("Risque d’hyperkaliémie. Vérifier potassium et reins.","High potassium risk. Check potassium and kidney function."),"https://www.nhs.uk/medicines/ramipril/taking-ramipril-with-other-medicines-and-herbal-supplements/"],
            ["Morphine + Lorazépam / Lorazepam",lang.t("Sédation et dépression respiratoire graves possibles.","Potential severe sedation and respiratory depression."),"https://www.canada.ca/en/health-canada/services/substance-use/controlled-illegal-drugs/benzodiazepines.html"],
            ["Sildenafil / Sildénafil + Nitroglycerin / Nitroglycérine",lang.t("Association contre-indiquée. Hypotension grave.","Contraindicated combination. Severe hypotension."),"https://www.nhs.uk/medicines/sildenafil-viagra/taking-sildenafil-with-other-medicines-and-herbal-supplements/"]
        ]
        List {
            Text(lang.t("Quatre exemples hors ligne. Aucun résultat ne garantit la sécurité. Confirmer chaque association avec le pharmacien.","Four offline examples. A missing result never implies safety. Confirm each combination with a pharmacist."))
            ForEach(rows.filter{q.isEmpty || $0[0].localizedStandardContains(q)},id:\.self) { row in
                VStack(alignment:.leading,spacing:8) {
                    Text(row[0]).bold()
                    Text(row[1])
                    Link(lang.t("Source en ligne","Online source"),destination:URL(string:row[2])!)
                }
            }
            Link(lang.t("Monographies • Santé Canada","Monographs • Health Canada"),destination:URL(string:"https://health-products.canada.ca/dpd-bdpp/index-eng.jsp")!)
        }.searchable(text:$q).navigationTitle("Interactions")
    }
}
struct Flags: View {
    let drug:Drug
    let lang:Lang
    var body: some View {
        let opioid = ["morphine","codeine","hydromorphone","oxycodone","fentanyl-patch","tramadol"].contains(drug.id)
        let high = opioid || drug.id.hasPrefix("insulin-") || (drug.category == .blood && !["asa","clopidogrel"].contains(drug.id)) || drug.watch.en.joined().lowercased().contains("high alert")
        let fall = opioid || drug.category == .psych || drug.category == .neuro || drug.watch.en.joined().lowercased().contains("fall")
        Section {
            if high { Label(lang.t("Alerte élevée","High alert"),systemImage:"exclamationmark.triangle.fill").foregroundColor(.red).bold() }
            if fall { Label(lang.t("Évaluer le risque de chute","Assess fall risk"),systemImage:"figure.walk").foregroundColor(.orange).bold() }
            if drug.watch.en.joined().lowercased().contains("crush") || ["nifedipine","felodipine","pantoprazole","metformin","metoprolol","diltiazem","morphine","oxycodone","venlafaxine","bupropion"].contains(drug.id) {
                Label(lang.t("Comprimés LP ou gastro-résistants • ne pas écraser sans confirmation pharmaceutique.","ER or enteric-coated tablets • do not crush without pharmacy confirmation."),systemImage:"pills.fill").foregroundColor(.indigo)
            }
            if drug.id.hasPrefix("ca-") { Text("DIN " + String(drug.id.dropFirst(3))).font(.subheadline.monospaced()) }
            Text(lang.t("Alertes partielles. Vérifier la forme exacte et la monographie.","Partial alerts. Check the exact formulation and monograph.")).font(.footnote)
            Link(lang.t("Santé Canada • Recherche par DIN","Health Canada • DIN lookup"),destination:URL(string:lang.t("https://health-products.canada.ca/dpd-bdpp/index-fra.jsp","https://health-products.canada.ca/dpd-bdpp/index-eng.jsp"))!)
        }
    }
}
