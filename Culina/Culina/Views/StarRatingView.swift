//
//  StarRatingView.swift
//  Week Peak
//
//  Created by Zacharias Paul Mähner on 23.08.25.
//
import SwiftUI

struct StarRatingView: View {
    @Binding var rating: Int
    var maximum: Int = 5
    
    var body: some View {
        HStack {
            ForEach(1...maximum, id: \.self) { index in
                Image(systemName: index <= rating ? "star.fill" : "star")
                    .foregroundColor(.yellow)
                    .onTapGesture {
                        rating = index
                    }
            }
        }
    }
}
