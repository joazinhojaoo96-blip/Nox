import SwiftUI

@main
struct NoxApp: App {
    var body: some Scene {
        WindowGroup { Guide().preferredColorScheme(.dark) }
    }
}

struct Guide: View {
    let mint = Color(red: 0.29, green: 1, blue: 0.76)
    let steps = [
        ("Ative a extensão", "Em Ajustes › Apps › Safari › Extensões, ative o Nox. Em versões anteriores, procure Safari direto em Ajustes."),
        ("Escolha os sites", "No menu de extensões do Safari, permita o acesso ao site do arquivo e aos sites onde quer usar o script."),
        ("Revise e instale", "Abra um arquivo .js e toque em Baixar no Nox. Confira o código e os endereços antes de instalar. Gerencie seus scripts no menu do Safari.")
    ]

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(red: 0.11, green: 0.07, blue: 0.29), .black],
                           startPoint: .topLeading, endPoint: .bottomTrailing).ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    HStack(spacing: 16) {
                        Image("logo").resizable().frame(width: 76, height: 76)
                            .clipShape(RoundedRectangle(cornerRadius: 19))
                        VStack(alignment: .leading) {
                            Text("Nox").font(.largeTitle.bold())
                            Text("Userscripts para Safari").foregroundStyle(mint)
                        }
                    }.padding(.vertical)
                    ForEach(steps.indices, id: \.self) { i in
                        HStack(alignment: .top, spacing: 14) {
                            Text(String(i+1)).font(.headline).foregroundColor(mint)
                                .frame(width: 32, height: 32).background(mint.opacity(0.12), in: Circle())
                            VStack(alignment: .leading, spacing: 6) {
                                Text(steps[i].0).font(.headline)
                                Text(steps[i].1).font(.subheadline).foregroundColor(.secondary).lineSpacing(3)
                            }
                        }
                    }
                    Divider()
                    Text("Teste o modo noturno").font(.title3.bold())
                    Text("Abra o exemplo no Safari e instale o script. Depois visite example.com.").foregroundColor(.secondary)
                    Link(destination: URL(string: "https://raw.githubusercontent.com/joazinhojaoo96-blip/Nox/main/example.user.js")!) {
                        Label("Abrir exemplo .js", systemImage: "arrow.down.doc").font(.headline)
                            .frame(maxWidth: .infinity).padding().foregroundColor(.black)
                            .background(mint, in: RoundedRectangle(cornerRadius: 16))
                    }
                    Link("Visitar example.com ↗", destination: URL(string: "https://example.com/")!)
                        .frame(maxWidth: .infinity).foregroundColor(mint)
                }.padding(24).frame(maxWidth: 580)
            }
        }
    }
}
