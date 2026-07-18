#ifndef RUNNER_WIN32_WINDOW_H_
#define RUNNER_WIN32_WINDOW_H_

#include <windows.h>

#include <functional>
#include <memory>
#include <string>

// Abstração de classe para uma janela Win32 compatível com DPI alto. Destinada a ser
// herdada por classes que desejam especializar com tratamento personalizado
// de renderização e entrada
class Win32Window {
 public:
  struct Point {
    unsigned int x;
    unsigned int y;
    Point(unsigned int x, unsigned int y) : x(x), y(y) {}
  };

  struct Size {
    unsigned int width;
    unsigned int height;
    Size(unsigned int width, unsigned int height)
        : width(width), height(height) {}
  };

  Win32Window();
  virtual ~Win32Window();

  // Cria uma janela win32 com |title| posicionada e dimensionada usando
  // |origin| e |size|. Novas janelas são criadas no monitor padrão. Os tamanhos
  // da janela são especificados ao SO em pixels físicos; portanto, para garantir um
  // tamanho consistente, esta função escalará a largura e a altura informadas
  // conforme apropriado para o monitor padrão. A janela permanece invisível até
  // |Show| ser chamado. Retorna true se a janela foi criada com sucesso.
  bool Create(const std::wstring& title, const Point& origin, const Size& size);

  // Exibe a janela atual. Retorna true se a janela foi exibida com sucesso.
  bool Show();

  // Libera os recursos do SO associados à janela.
  void Destroy();

  // Insere |content| na árvore de janelas.
  void SetChildContent(HWND content);

  // Retorna o handle da janela subjacente para permitir que clientes definam ícone e outras
  // propriedades da janela. Retorna nullptr se a janela foi destruída.
  HWND GetHandle();

  // Se true, fechar esta janela encerrará o aplicativo.
  void SetQuitOnClose(bool quit_on_close);

  // Retorna um RECT representando os limites da área do cliente atual.
  RECT GetClientArea();

 protected:
  // Processa e encaminha mensagens relevantes da janela para tratamento de mouse,
  // alteração de tamanho e DPI. Delega o tratamento a sobrecargas de membros que
  // classes derivadas podem implementar.
  virtual LRESULT MessageHandler(HWND window,
                                 UINT const message,
                                 WPARAM const wparam,
                                 LPARAM const lparam) noexcept;

  // Chamado quando CreateAndShow é invocado, permitindo configuração relacionada à janela
  // na subclasse. Subclasses devem retornar false se a configuração falhar.
  virtual bool OnCreate();

  // Chamado quando Destroy é invocado.
  virtual void OnDestroy();

 private:
  friend class WindowClassRegistrar;

  // Callback do SO chamado pela bomba de mensagens. Trata a mensagem WM_NCCREATE,
  // enviada quando a área não cliente está sendo criada, e habilita o escalonamento
  // automático de DPI da área não cliente para que ela responda automaticamente
  // a alterações de DPI. Todas as outras mensagens são tratadas por
  // MessageHandler.
  static LRESULT CALLBACK WndProc(HWND const window,
                                  UINT const message,
                                  WPARAM const wparam,
                                  LPARAM const lparam) noexcept;

  // Obtém o ponteiro da instância da classe para |window|
  static Win32Window* GetThisFromHandle(HWND const window) noexcept;

  // Atualiza o tema da moldura da janela para corresponder ao tema do sistema.
  static void UpdateTheme(HWND const window);

  bool quit_on_close_ = false;

  // handle da janela de nível superior.
  HWND window_handle_ = nullptr;

  // handle da janela do conteúdo hospedado.
  HWND child_content_ = nullptr;
};

#endif  // RUNNER_WIN32_WINDOW_H_
