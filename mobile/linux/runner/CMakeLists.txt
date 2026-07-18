cmake_minimum_required(VERSION 3.13)
project(runner LANGUAGES CXX)

# Define o target do aplicativo. Para alterar o nome, mude BINARY_NAME no
# CMakeLists.txt de nível superior, não o valor aqui, ou `flutter run` deixará
# de funcionar.
#
# Novos arquivos-fonte adicionados ao aplicativo devem ser incluídos aqui.
add_executable(${BINARY_NAME}
  "main.cc"
  "my_application.cc"
  "${FLUTTER_MANAGED_DIR}/generated_plugin_registrant.cc"
)

# Aplica o conjunto padrão de configurações de build. Pode ser removido em
# aplicativos que precisem de configurações diferentes.
apply_standard_settings(${BINARY_NAME})

# Adiciona definições de pré-processador para o ID do aplicativo.
add_definitions(-DAPPLICATION_ID="${APPLICATION_ID}")

# Adiciona bibliotecas de dependência. Inclua aqui dependências específicas do aplicativo.
target_link_libraries(${BINARY_NAME} PRIVATE flutter)
target_link_libraries(${BINARY_NAME} PRIVATE PkgConfig::GTK)

target_include_directories(${BINARY_NAME} PRIVATE "${CMAKE_SOURCE_DIR}")
