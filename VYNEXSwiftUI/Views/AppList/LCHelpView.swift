//
//  LCHelpView.swift
//  VyNEXSwiftUI
//
//  Created by s s on 2025/1/4.
//

import SwiftUI

struct LCHelpView : View {
    @Binding var isPresent : Bool
    @State var helpURL = URL(string: "https://github.com/ngohuan2208-stack/VYNEX/blob/main/docs/KNOWN_LIMITATIONS.md")!
    
    var body: some View {
        SafariView(url: $helpURL)
    }
}
