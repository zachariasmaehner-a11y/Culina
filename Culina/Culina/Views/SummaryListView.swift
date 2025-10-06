//
//  SummaryListView.swift
//  Week Peak
//
//  Created by Zacharias Mähner on 21.04.25.
//
import SwiftUI

struct SummaryListView: View {
    @EnvironmentObject var summaryStore: SummaryStore

    var body: some View {
        List(summaryStore.items) { ingredient in
            HStack {
                Text(ingredient.quantity)
                    .frame(width: 60, alignment: .trailing)
                Text(ingredient.unit)
                    .frame(width: 60, alignment: .leading)
                Text(ingredient.name)
            }
        }
        .navigationTitle("Einkaufsliste")
    }
}

struct SummaryListView_Previews: PreviewProvider {
    static var previews: some View {
        SummaryListView()
            .environmentObject(SummaryStore())
    }
}

