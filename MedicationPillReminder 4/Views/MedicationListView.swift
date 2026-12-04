import SwiftUI

struct MedicationListView: View {
    @EnvironmentObject private var store: MedicationStore
    @State private var searchText = ""
    @State private var selectedForm: MedicationForm?
    @State private var selectedPeriod: DosePeriod?
    @State private var showingAdd = false
    @State private var pendingDelete: Medication?
    @State private var showingDeleteConfirmation = false

    private var filtered: [Medication] { store.search(searchText, form: selectedForm, period: selectedPeriod) }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Picker("Form", selection: $selectedForm) {
                        Text("All forms").tag(MedicationForm?.none)
                        ForEach(MedicationForm.allCases) { form in Text(form.rawValue).tag(Optional(form)) }
                    }
                    Picker("Time", selection: $selectedPeriod) {
                        Text("All times").tag(DosePeriod?.none)
                        ForEach(DosePeriod.allCases) { period in Text(period.rawValue).tag(Optional(period)) }
                    }
                }
                Section("Medicines") {
                    if filtered.isEmpty {
                        ContentUnavailableView("No medications found", systemImage: "pills",
                                              description: Text("Add a medication or adjust your search and filters."))
                    }
                    ForEach(filtered) { medicine in
                        NavigationLink {
                            MedicationDetailView(medication: medicine)
                        } label: {
                            MedicationRow(medication: medicine)
                        }
                        .swipeActions {
                            Button(role: .destructive) {
                                pendingDelete = medicine
                                showingDeleteConfirmation = true
                            } label: { Label("Delete", systemImage: "trash") }
                        }
                    }
                }
            }
            .searchable(text: $searchText, prompt: "Search medicines")
            .navigationTitle("Medications")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showingAdd = true } label: { Image(systemName: "plus.circle.fill") }
                }
            }
            .sheet(isPresented: $showingAdd) { MedicationFormView() }
            .alert("Delete medication schedule?", isPresented: $showingDeleteConfirmation) {
                Button("Cancel", role: .cancel) { pendingDelete = nil }
                Button("Delete", role: .destructive) {
                    if let medicine = pendingDelete { store.delete(medicine) }
                    pendingDelete = nil
                }
            } message: {
                Text("Are you sure you want to delete this medication schedule?")
            }
        }
    }
}
