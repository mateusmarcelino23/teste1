import 'package:flutter/material.dart'; // importa o pacote para usar os widgets do Flutter
import 'dart:convert'; // para converter dados entre json e objetos no dart
import 'package:http/http.dart' as http; // para fazer requisições http
import '../widgets/modal_simulacao.dart'; // importa widget do modal com dados e gráfico da simulação
import '../widgets/textfield_formato.dart'; // importa formato padrão dos campos textfield da página
import '../widgets/max_number_formatter.dart'; // importa o widget de número máximo de meses para a projeção
import 'package:flutter/services.dart'; // pacote para editar formato dos textos dos campos textfield

class TelaSimulacao extends StatefulWidget {
  // inicia a class com o tipo de widget dinâmico porque a página precisa guardar informações
  const TelaSimulacao({super.key}); // construtor da classe

  @override
  State<TelaSimulacao> createState() => _SimulacaoState(); // criando state para fazer a próxima classe (statefulwdget precisa de duas classes)
}

class _SimulacaoState extends State<TelaSimulacao> {
  // classe essencial especialmente para statefulwidget onde será construída a tela

  String?
  _regimeSelecionado; // variável criada para atualizar regime tributário escolhido pelo usuário
  int _resetCounter = 0;

  final _formKey = GlobalKey<FormState>();

  final Map<String, TextEditingController> _controllers = {
    'faturamento': TextEditingController(),
    'custos_variaveis': TextEditingController(),
    'custos_fixos': TextEditingController(),
    'projecao': TextEditingController(),
  };

  void _resetarTudo() {
    // Limpa todos os controllers de uma vez
    for (var controller in _controllers.values) {
      controller.clear();
    }

    // Reseta o Form e as variáveis soltas na tela
    _formKey.currentState?.reset();
    setState(() {
      _regimeSelecionado = null;
      _resetCounter++;
    });
  }

  String resultadoCard = ""; // variável para guardar resposta vindo do php
  bool _isLoading =
      false; // variável para o carregamento dos dados antes da resposta

  Future<void> enviarDadosPHP() async {
    // função criada para enviar os dados preenchidos pelo usuário em cada campo do formulário para a api
    final url = Uri.parse(
      'http://localhost:8000/backend/simular.php',
    ); // pega a url da api

      if (!_formKey.currentState!.validate()) {
      // Se algum campo estiver inválido/vazio, a função para aqui!
      return;
    }

    setState(() {
      _isLoading = true;
    }); // atualiza a interface para mostrar o loading na tela

    try {
      // inicia bloco try-catch para capturar possíveis falhas na internet ou erros inesperados
      final resposta = await http.post(
        // envia a requisição http do tipo post para o servidor e aguarda a resposta
        url,
        headers: {
          "Content-Type": "application/json",
        }, // os dados enviados serão em formato json
        body: jsonEncode({
          // dados enviados em formato de controller convertidos para o formato da api
          "faturamento": _controllers['faturamento']!.text.trim(),
          "regime": _regimeSelecionado,
          "custos_variaveis": _controllers['custos_variaveis']!.text.trim(),
          "custos_fixos": _controllers['custos_fixos']!.text.trim(),
          "projecao_meses": _controllers['projecao']!.text.trim(),
        }),
      );

      if (!mounted) return;

      if (resposta.statusCode == 200) {
        // se a resposta for bem sucedida
        final dadosResposta = jsonDecode(
          resposta.body,
        ); // o json retorna os resultados da api
        final indicadores =
            dadosResposta['indicadores'] as Map<String, dynamic>;
        final grafico = (dadosResposta['grafico'] as List<dynamic>?) ?? [];
        _exibirResultado(indicadores, grafico);

        _resetarTudo();
      } else {
        debugPrint(
          "Erro no servidor: ${resposta.statusCode}",
        ); // se a resposta tiver falhado, o card mostrará o erro no servidor
      }
    } catch (e) {
      // caso ocorra falha de rede, falta de internet ou erro na conversão de dados do JSON, exibe a mensagem de erro na tela
      debugPrint("Falha na conexão: $e");
    } finally {
      // Garante que o indicador de carregamento seja desativado ao final do processo, dando certo ou errado
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _exibirResultado(
    // função para exibir resultado
    Map<String, dynamic> indicadores,
    List<dynamic> grafico,
  ) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return modalResultado(indicadores: indicadores, grafico: grafico);
      },
    );
  }

  @override
  void dispose() {
    _controllers['faturamento']!.dispose();
    _controllers['custos_variaveis']!.dispose();
    _controllers['custos_fixos']!.dispose();
    _controllers['projecao']!.dispose();

    super.dispose();
  } // garante que as variáveis não pesem desnecessariamente na memória RAM

  @override
  Widget build(BuildContext context) {
    // construindo widget
    return Form(
      key: _formKey,
      child: Scaffold(
        // estrutura básica da página
        backgroundColor: const Color(0xFF212127), // cor de fundo

        appBar: AppBar(
          title: const Text('Fazer Simulação'),
        ), // título na barra superior

        body: Center(
          // todos os elementos ficarão no centro da tela
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 24.0,
              ), // distância entre os elementos e as bordas da tela

              child: Container(
                width: double
                    .infinity, // Faz a caixa ocupar toda a largura disponível
                padding: const EdgeInsets.all(
                  16,
                ), // Espaçamento interno (para os itens não colarem na borda)
                decoration: BoxDecoration(
                  color: Color.fromARGB(255, 44, 43, 58),
                  borderRadius: BorderRadius.circular(5), // Cantos arredondados
                  border: Border.all(color: Colors.grey), // Borda (opcional)
                ),
                // conteúdo do container é uma coluna
                child: Column(
                  children: [
                    // todos os elementos da coluna
                    CustomTextFormField(
                      // campo de texto
                      controller:
                          _controllers['faturamento']!, // transforma a variável do início em um valor para criar o cálculo na saída
                      labelText: 'Faturamento Bruto (Em R\$)',
                    ),

                    const SizedBox(
                      height: 50,
                    ), // distância entre um campo e outro no formulário

                    DropdownButtonFormField<String>(
                      key: ValueKey(_resetCounter),
                      initialValue: _regimeSelecionado,
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Por favor, selecione o regime tributário';
                        }
                        return null;
                      },
                      // campo de seleção
                      style: TextStyle(
                        color: Colors.white,
                      ), // estilo da opção selecionado pelo usuário no campo
                      decoration: InputDecoration(
                        // colocar decoração
                        labelText: 'Regime Tributário',
                        labelStyle: TextStyle(color: Colors.white),
                      ), //estilo das opções que aparecem para selecionar

                      selectedItemBuilder: (BuildContext context) {
                        // estilo do item no formulário quando ele for selecionado
                        return [
                          'Simples Nacional',
                          'Lucro Presumido',
                          'Lucro Real',
                        ].map((String texto) {
                          // percorre as opções disponíveis, a string recebe cada item e "texto" é o nome dado ao item atual
                          return Text(
                            // cria o texto de cada opção
                            texto, // transforma cada nome em um widget de texto
                            style: const TextStyle(
                              color: Colors.white,
                            ), // estilo do texto
                          );
                        }).toList(); // converte o resultado em uma lista
                      },

                      items: [
                        DropdownMenuItem(
                          value: 'simples',
                          child: const Text(
                            'Simples Nacional',
                            style: TextStyle(color: Colors.black),
                          ),
                        ),

                        DropdownMenuItem(
                          value: 'presumido',
                          child: const Text(
                            'Lucro Presumido',
                            style: TextStyle(color: Colors.black),
                          ),
                        ),

                        DropdownMenuItem(
                          value: 'real',
                          child: const Text(
                            'Lucro Real',
                            style: TextStyle(color: Colors.black),
                          ),
                        ),
                      ], // opções com seus valores e a forma escrita que o usuário vê

                      onChanged: (novoValor) {
                        // a partir do momento que o usuário clicar em uma nova opção, ela vai ser escolhida como novo valor
                        setState(() {
                          // atualização do campo
                          _regimeSelecionado =
                              novoValor; // variável do regime tributário se torna o novo valor selecionado
                        });
                      },
                    ),

                    const SizedBox(height: 50),

                    CustomTextFormField(
                      controller: _controllers['custos_variaveis']!,
                      labelText: 'Custos Variáveis (Em R\$)',
                    ),

                    const SizedBox(height: 50),

                    CustomTextFormField(
                      controller: _controllers['custos_fixos']!,
                      labelText: 'Custos Fixos Mensais (Em R\$)',
                    ),

                    const SizedBox(height: 50),

                    CustomTextFormField(
                      controller: _controllers['projecao']!,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        const MaxNumberFormatter(60),
                      ],
                      labelText: 'Projeção de Meses (1-60)',
                    ),

                    const SizedBox(height: 70),

                    ElevatedButton(
                      // botão de fazer a simulação
                      onPressed: _isLoading
                          ? null
                          : enviarDadosPHP, // ao pressionar o botão, o sistema envia os dados e espera a resposta do json

                      child: _isLoading
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: Colors.white,
                              ),
                            )
                          : const Text('Fazer Simulação'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
