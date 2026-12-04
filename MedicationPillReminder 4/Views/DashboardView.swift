import SwiftUI

struct DashboardView: View {
    @EnvironmentObject private var store: MedicationStore
    @State private var pendingDelete: Medication?
    @State private var showingDeleteConfirmation = false

    private var lowStock: [Medication] { store.activeMedications.filter { $0.remainingCount <= 5 } }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading, spacing: 5) {
                        Text(Date.now.formatted(date: .complete, time: .omitted)).font(.subheadline).foregroundStyle(.secondary)
                        Text("Today's Overview").font(.largeTitle.bold())
                    }
                    HStack(spacing: 12) {
                        MetricCard(title: "Medicines", value: "\(store.activeMedications.count)", icon: "pills.fill", color: .teal)
                        MetricCard(title: "Taken", value: "\(store.takenCountToday)", icon: "checkmark.circle.fill", color: .green)
                        MetricCard(title: "Missed", value: "\(store.missedCountToday)", icon: "exclamationmark.circle.fill", color: .orange)
                    }
                    if !lowStock.isEmpty {
                        Label("Low stock: " + lowStock.map(\.name).joined(separator: ", "), systemImage: "exclamationmark.triangle.fill")
                            .font(.subheadline).foregroundStyle(.orange)
                            .padding().frame(maxWidth: .infinity, alignment: .leading)
                            .background(.orange.opacity(0.10), in: RoundedRectangle(cornerRadius: 14))
                    }
                    HStack {
                        Text("Today's Schedule").font(.title2.bold())
                        Spacer()
                        Text("\(store.todayRecords.count) doses").foregroundStyle(.secondary).font(.caption)
                    }
                    if store.todayRecords.isEmpty {
                        ContentUnavailableView("No doses scheduled", systemImage: "calendar")
                    } else {
                        ForEach(store.todayRecords) { record in DoseRow(record: record) }
                    }

                    Text("All Assigned Schedules").font(.title2.bold())
                    if store.activeMedications.isEmpty {
                        ContentUnavailableView("No medication schedules", systemImage: "pills",
                                               description: Text("Add a medication to see its assigned schedule here."))
                    } else {
                        ForEach(store.activeMedications) { medicine in
                            VStack(alignment: .leading, spacing: 9) {
                                HStack(alignment: .top) {
                                    Label(medicine.name, systemImage: "pills.fill")
                                        .font(.headline).foregroundStyle(.teal)
                                    Spacer()
                                    Button(role: .destructive) {
                                        pendingDelete = medicine
                                        showingDeleteConfirmation = true
                                    } label: { Label("Delete", systemImage: "trash") }
                                    .labelStyle(.iconOnly)
                                    .accessibilityLabel("Delete schedule for \(medicine.name)")
                                }
                                LabeledContent("Dosage", value: medicine.dosage)
                                LabeledContent("Reminder times", value: medicine.scheduleDescription.isEmpty ? "Not set" : medicine.scheduleDescription)
                                LabeledContent("Start date", value: medicine.startDate.formatted(date: .abbreviated, time: .omitted))
                                LabeledContent("End date", value: medicine.endDate?.formatted(date: .abbreviated, time: .omitted) ?? "No end date")
                            }
                            .padding()
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 15))
                        }
                    }
                }.padding()
            }
            .navigationTitle("Dashboard")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { store.refreshMissedDoses() } label: { Image(systemName: "arrow.clockwise") }
                }
            }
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

private struct MetricCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: icon).foregroundStyle(color)
            Text(value).font(.title.bold())
            Text(title).font(.caption).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading).padding()
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 16))
    }
}
