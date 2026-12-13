//
//  GameView.swift
//  MyApp
//
//  Created by JIMI HUANG on 12/12/26.
//
import SwiftUI

struct GameView: View {
    var body: some View {
        ZStack {
            Color(red: 0.984, green: 0.980, blue: 0.969).ignoresSafeArea()
            Text("In Development")
        }
        .withBackButton()
    }
}
