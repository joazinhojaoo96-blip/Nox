# Nox

<img src="Icon.png" width="96" alt="Nox">

Gerenciador de userscripts em português para Safari no iOS 16 ou posterior. O app baixa e importa userscripts, guarda uma biblioteca local e oferece um catálogo HTTPS. O painel da extensão mantém sua própria lista de scripts instalados.

## Baixar o IPA

Em [Actions](https://github.com/joazinhojaoo96-blip/Nox/actions/workflows/ios.yml), abra uma execução concluída com sucesso e baixe **Nox-iOS-unsigned** em **Artifacts** com sua conta do GitHub. Extraia o ZIP para obter Nox.ipa. O pacote inclui NoxSafari.appex. Para uso no aparelho, assine ambos os alvos com perfis compatíveis.

## Usar o Baixador e Userscripts

- **Baixador:** cole uma URL HTTPS direta ou com redirecionamento HTTPS que retorne um userscript válido. Páginas HTML não são scripts.
- **Importar Userscript:** selecione um arquivo `.js` pelo app Arquivos, confira seu código e salve na biblioteca.
- **Userscripts:** consulte os scripts salvos e busque no catálogo JSON curado (`catalog.json`), servido pelo GitHub. Não é a API do Greasy Fork; o catálogo inicial contém exemplos para example.com.
- Para ativar um script salvo, exporte-o para Arquivos, abra o painel Nox no Safari, toque em **Importar Userscript**, selecione o arquivo e confirme **Instalar**. A biblioteca nativa e a instalada no Safari ficam separadas; nenhuma importação executa código automaticamente. São necessárias as permissões normais da extensão no Safari.

## Experimentar

1. Abra o Nox uma vez. Em Ajustes › Apps › Safari › Extensões, ative o Nox. No iOS 16 e 17, comece em Ajustes › Safari.
2. No Safari, abra [o exemplo](https://raw.githubusercontent.com/joazinhojaoo96-blip/Nox/main/example.user.js). Permita o acesso a raw.githubusercontent.com e recarregue a página.
3. Toque em **Baixar no Nox**. Revise o código e os endereços. Use **Baixar .js** para salvar uma cópia ou **Instalar** para ativar o script.
4. Abra [example.com](https://example.com/), autorize o Nox nesse domínio e recarregue. Procure a lua ao lado do título.
5. No menu do Safari, abra Nox para editar, desativar ou excluir. Recarregue após alterações.

Se o servidor força o download, mostra HTML ou o Safari não permite a extensão na página, use **＋ Novo** no painel para colar o código. Para um .js comum, insira o cabeçalho e ajuste @match ao endereço desejado.

## Compatibilidade

- Requer @name e @match, com @grant none ou sem permissões. Aceita @exclude e @exclude-match no formato de @match. Limite de 500 mil caracteres por script e armazenamento sujeito à cota do Safari.
- Execução em document-end no contexto da página principal HTTP ou HTTPS. A política de conteúdo do site pode bloquear scripts inline. Sem suporte a GM_*, @require, @include ou atualizações automáticas.
- Autorize somente os sites necessários. O código instalado pode ler e alterar dados da página. Remova o script e recarregue para interromper sua execução nas próximas visitas.

## Desenvolvimento

Em macOS com Xcode, XcodeGen e Node 22 ou posterior, execute `node --test tests/*.test.js` e `bash build.sh`. O script gera Nox.xcodeproj e build/Nox.ipa. Para executar no dispositivo pelo Xcode, selecione sua equipe em Signing & Capabilities para os dois alvos, ajuste os identificadores mantendo o prefixo comum e execute o esquema Nox.
