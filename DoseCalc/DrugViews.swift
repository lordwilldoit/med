import SwiftUI

// MARK: - List

struct DrugListView: View {
    let lang: Lang
    @StateObject private var store = CustomDrugStore()
    @State private var query = ""
    @State private var category: DrugCategory? = nil
    @State private var editing: CustomDrug? = nil

    private var filtered: [Drug] {
        let base = category.map { c in DrugLibrary.all.filter { $0.category == c } } ?? DrugLibrary.all
        return DrugLibrary.search(base, query: query)
            .sorted { $0.name.text(lang).localizedCaseInsensitiveCompare($1.name.text(lang)) == .orderedAscending }
    }

    private var filteredCustom: [CustomDrug] {
        let q = query.trimmingCharacters(in: .whitespaces)
            .folding(options: [.diacriticInsensitive, .caseInsensitive], locale: nil)
        guard category == nil else { return [] }
        return q.isEmpty ? store.drugs : store.drugs.filter { $0.searchText.contains(q) }
    }

    var personal = false
    @AppStorage("savedCards") private var saved = ""
    @State private var onlySaved = false
    private var picks: [Drug] {
        let ids = Set(saved.split(separator: ",").map(String.init))
        return filtered.filter { !onlySaved || ids.contains($0.id) }
    }
    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                        TextField(lang.t("Nom, marque ou classe","Name, brand or class"), text: $query)
                            .autocorrectionDisabled()
                        if !query.isEmpty { Button { query = "" } label: { Image(systemName: "xmark.circle.fill") } }
                    }.padding(14).background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16))
                    if personal {
                        Button { editing = CustomDrug() } label: {
                            Label(lang.t("Ajouter un médicament","Add medication"), systemImage: "plus.circle.fill")
                                .frame(maxWidth: .infinity).padding(10)
                        }.buttonStyle(.borderedProminent)
                        ForEach(filteredCustom) { d in
                            NavigationLink(value: d) {
                                DrugRow(name: d.name, subtitle: d.drugClass, icon: "person.fill")
                            }.buttonStyle(.plain)
                        }
                        if filteredCustom.isEmpty {
                            Text(lang.t("Aucune fiche personnelle à afficher.","No personal cards to display.")).foregroundStyle(.secondary)
                        }
                    } else {
                        filters
                        Text("\(picks.count) " + lang.t("médicaments","medications"))
                            .font(.subheadline.bold()).foregroundStyle(.secondary)
                        if picks.isEmpty { Text(lang.t("Aucun résultat","No results")) }
                        ForEach(picks) { d in
                            HStack {
                                NavigationLink(value: d) { row(d) }.buttonStyle(.plain)
                                Button {
                                    var ids = Set(saved.split(separator: ",").map(String.init))
                                    if !ids.insert(d.id).inserted { ids.remove(d.id) }
                                    saved = ids.sorted().joined(separator: ",")
                                } label: {
                                    Image(systemName: saved.split(separator: ",").contains(Substring(d.id)) ? "bookmark.fill" : "bookmark")
                                        .frame(width: 42,height: 48)
                                }.accessibilityLabel(lang.t("Favori","Bookmark"))
                            }.padding(.trailing, 5).background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18))
                        }
                    }
                }.padding()
            }
            .scrollDismissesKeyboard(.immediately)
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle(personal ? lang.t("Mes médicaments","My medications") : lang.t("Répertoire","Library"))
            .navigationDestination(for: Drug.self) { DrugDetailView(drug: $0, lang: lang) }
            .navigationDestination(for: CustomDrug.self) { d in CustomDrugDetailView(drugID: d.id, store: store, lang: lang) }
            .toolbar { ToolbarItem(placement: .navigationBarTrailing) { LangPicker() } }
            .sheet(item: $editing) { d in CustomDrugForm(drug: d, store: store, lang: lang) }
        }
    }
    private var filters: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack {
                chip(lang.t("Tous","All"), category == nil && !onlySaved) { category = nil; onlySaved = false }
                chip(lang.t("Favoris","Saved"), onlySaved) { category = nil; onlySaved = true }
                ForEach(DrugCategory.allCases) { c in
                    chip(c.title(lang), category == c) { category = c; onlySaved = false }
                }
            }
        }
    }
    private func chip(_ title: String, _ active: Bool, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title).font(.subheadline.bold()).padding(.horizontal, 16).padding(.vertical, 11)
                .foregroundColor(active ? .white : .primary)
                .background(active ? Color.indigo : Color(uiColor: .secondarySystemGroupedBackground), in: Capsule())
        }
    }

    private func row(_ d: Drug) -> some View {
        DrugRow(name: d.name.text(lang),
                subtitle: d.brands.isEmpty ? d.drugClass.text(lang) : d.brands.joined(separator: ", ") + " · " + d.drugClass.text(lang),
                icon: d.category.icon)
    }

}

struct DrugRow: View {
    let name: String
    let subtitle: String
    let icon: String
    private var accent: Color {
        switch icon {
        case "heart", "drop": return .pink
        case "brain", "moon.zzz": return .purple
        case "bandage", "syringe": return .orange
        case "lungs", "leaf": return .teal
        default: return .blue
        }
    }

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.headline)
                .foregroundStyle(accent)
                .frame(width: 40, height: 40)
                .background(accent.opacity(0.12), in: RoundedRectangle(cornerRadius: 12))
            VStack(alignment: .leading, spacing: 4) {
                Text(name).font(.headline).padding(.top, 4)
                if !subtitle.isEmpty {
                    Text(subtitle).font(.subheadline).foregroundStyle(.secondary).lineLimit(2)
                }
            }
        }.padding(14).frame(maxWidth: .infinity, alignment: .leading).background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18))
    }
}

// MARK: - Detail

struct DrugInfoSections: View {
    let lang: Lang
    let name: String
    let brands: String
    let drugClass: String
    let why: [String]
    let sideEffects: [String]
    let watch: [String]

    var body: some View {
        Section {
            VStack(alignment: .leading, spacing: 4) {
                Label(name, systemImage: "pills.fill").font(.title.bold())
                if !brands.isEmpty {
                    Text(brands).foregroundColor(.white.opacity(0.9))
                }
            }
            .padding(.vertical, 16).foregroundColor(.white)
        }.listRowBackground(LinearGradient(colors: [.indigo, Color(red: 0.16, green: 0.24, blue: 0.54)], startPoint: .leading, endPoint: .trailing))
        if !drugClass.isEmpty {
            Section(lang.t("Classe", "Class")) {
                Text(drugClass)
            }
        }
        bullets(lang.t("Pourquoi on le donne", "Why it's given"), why, icon: "checkmark.circle", color: .green)
        bullets(lang.t("Effets secondaires", "Side effects"), sideEffects, icon: "exclamationmark.circle", color: .orange)
        bullets(lang.t("À surveiller", "What to watch"), watch, icon: "eye", color: .blue)
    }

    @ViewBuilder
    private func bullets(_ title: String, _ items: [String], icon: String, color: Color) -> some View {
        if !items.isEmpty {
            Section {
                ForEach(items.indices, id: \.self) { i in
                    Text(items[i]).padding(.vertical, 2)
                }
            } header: {
                Label(title, systemImage: icon).font(.headline).foregroundStyle(color).textCase(nil)
            }
        }
    }
}

struct DrugDetailView: View {
    @AppStorage("recent") private var recent = ""
    let drug: Drug
    let lang: Lang

    var body: some View {
        List {
            DrugInfoSections(lang: lang,
                             name: drug.name.text(lang),
                             brands: drug.brands.joined(separator: " · "),
                             drugClass: drug.drugClass.text(lang),
                             why: drug.why.items(lang),
                             sideEffects: drug.sideEffects.items(lang),
                             watch: drug.watch.items(lang))
            Flags(drug:drug,lang:lang)
            Section {
                Text(lang.t("Étude seulement. Certaines fiches résument la classe. Marques et formulations variables. Vérifie avec la FADM et le pharmacien.",
                            "Study only. Some cards summarize the drug class. Brands and formulations vary. Check the MAR and the pharmacist."))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .onAppear {
            var history = recent.split(separator:",").map(String.init).filter { $0 != drug.id }
            history.insert(drug.id,at:0)
            recent = history.prefix(8).joined(separator:",")
        }
        .navigationTitle(drug.name.text(lang))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .navigationBarTrailing) { LangPicker() } }
    }
}

struct CustomDrugDetailView: View {
    let drugID: UUID
    @ObservedObject var store: CustomDrugStore
    let lang: Lang
    @State private var editing: CustomDrug? = nil
    @State private var confirmDelete = false
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Group {
            if let d = store.drugs.first(where: { $0.id == drugID }) {
                List {
                    DrugInfoSections(lang: lang,
                                     name: d.name,
                                     brands: d.brands,
                                     drugClass: d.drugClass,
                                     why: CustomDrug.lines(d.why),
                                     sideEffects: CustomDrug.lines(d.sideEffects),
                                     watch: CustomDrug.lines(d.watch))
                    Section {
                        Button(lang.t("Supprimer", "Delete"), role: .destructive) { confirmDelete = true }
                    }
                }
                .navigationTitle(d.name)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .navigationBarTrailing) {
                        Button(lang.t("Modifier", "Edit")) { editing = d }
                    }
                }
                .sheet(item: $editing) { CustomDrugForm(drug: $0, store: store, lang: lang) }
                .confirmationDialog(lang.t("Supprimer ce médicament?", "Delete this medication?"),
                                    isPresented: $confirmDelete, titleVisibility: .visible) {
                    Button(lang.t("Supprimer", "Delete"), role: .destructive) {
                        store.delete(d)
                        dismiss()
                    }
                }
            } else {
                Text(lang.t("Médicament supprimé.", "Medication deleted.")).foregroundStyle(.secondary)
            }
        }
    }
}

// MARK: - Add / edit form

struct CustomDrugForm: View {
    @State var drug: CustomDrug
    @ObservedObject var store: CustomDrugStore
    let lang: Lang
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section(lang.t("Nom", "Name")) {
                    TextField(lang.t("Nom générique", "Generic name"), text: $drug.name)
                    TextField(lang.t("Noms commerciaux", "Brand names"), text: $drug.brands)
                    TextField(lang.t("Classe", "Class"), text: $drug.drugClass)
                }
                multiline(lang.t("Pourquoi on le donne", "Why it's given"), $drug.why)
                multiline(lang.t("Effets secondaires", "Side effects"), $drug.sideEffects)
                multiline(lang.t("À surveiller", "What to watch"), $drug.watch)
            }
            .navigationTitle(lang.t("Mon médicament", "My medication"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(lang.t("Annuler", "Cancel")) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(lang.t("Enregistrer", "Save")) {
                        drug.name = drug.name.trimmingCharacters(in: .whitespaces)
                        store.save(drug)
                        dismiss()
                    }
                    .disabled(drug.name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }

    private func multiline(_ title: String, _ text: Binding<String>) -> some View {
        Section {
            TextField(title, text: text, axis: .vertical)
                .lineLimit(3...10)
        } header: {
            Text(title)
        } footer: {
            Text(lang.t("Un élément par ligne.", "One item per line."))
        }
    }
}
