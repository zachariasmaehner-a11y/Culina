//
//  SummaryStore.swift
//  Week Peak
//
//  Created by Zacharias Mähner on 21.04.25.
//
import Foundation
import Combine

class SummaryStore: ObservableObject {
  @Published var items: [Ingredient] = []
}
