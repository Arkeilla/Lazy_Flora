//
//  PlantStack.swift
//  Lazy Flora
//
//  Created by JIMI HUANG on 12/19/26.
//

import SwiftUI

struct PlantStack: View {
    let plant: String   // "basil", "tomato", "sunflower", "strawberry", "cactus"
    let stage: Int      // 0 to 4

    var body: some View {
        ZStack {
            Image("Pot").resizable().scaledToFit()
            Image("\(plant)_\(stage)").resizable().scaledToFit()
        }
    }
}

#Preview {
    PlantStack(plant: "sunflower", stage: 5)
        .frame(width: 300)
        .padding()
        .background(Color(red: 0.984, green: 0.980, blue: 0.969))
}
