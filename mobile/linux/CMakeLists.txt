# Configuração no nível do projeto.
cmake_minimum_required(VERSION 3.13)
project(runner LANGUAGES CXX)

# Nome do executável gerado para o aplicativo. Altere aqui para mudar
# o nome do arquivo em disco do aplicativo.
set(BINARY_NAME "talk_to_you_mobile")
# Identificador único da aplicação GTK. Veja:
# https://wiki.gnome.org/HowDoI/ChooseApplicationID
set(APPLICATION_ID "br.com.edmar.talktoyou.talk_to_you_mobile")

# Adere explicitamente a comportamentos modernos do CMake para evitar avisos
# em versões recentes do CMake.
cmake_policy(SET CMP0063 NEW)

# Carrega bibliotecas empacotadas do diretório lib/ relativo ao binário.
set(CMAKE_INSTALL_RPATH "$ORIGIN/lib")

# Sistema de arquivos raiz para cross-building.
if(FLUTTER_TARGET_PLATFORM_SYSROOT)
  set(CMAKE_SYSROOT ${FLUTTER_TARGET_PLATFORM_SYSROOT})
  set(CMAKE_FIND_ROOT_PATH ${CMAKE_SYSROOT})
  set(CMAKE_FIND_ROOT_PATH_MODE_PROGRAM NEVER)
  set(CMAKE_FIND_ROOT_PATH_MODE_PACKAGE ONLY)
  set(CMAKE_FIND_ROOT_PATH_MODE_LIBRARY ONLY)
  set(CMAKE_FIND_ROOT_PATH_MODE_INCLUDE ONLY)
endif()

# Define opções de configuração de build.
if(NOT CMAKE_BUILD_TYPE AND NOT CMAKE_CONFIGURATION_TYPES)
  set(CMAKE_BUILD_TYPE "Debug" CACHE
    STRING "Flutter build mode" FORCE)
  set_property(CACHE CMAKE_BUILD_TYPE PROPERTY STRINGS
    "Debug" "Profile" "Release")
endif()

# Configurações de compilação que devem ser aplicadas à maioria dos targets.
#
# Tenha cuidado ao adicionar novas opções aqui, pois os plugins usam esta
# função por padrão. Na maioria dos casos, adicione novas opções a targets
# específicos em vez de modificar esta função.
function(APPLY_STANDARD_SETTINGS TARGET)
  target_compile_features(${TARGET} PUBLIC cxx_std_14)
  target_compile_options(${TARGET} PRIVATE -Wall -Werror)
  target_compile_options(${TARGET} PRIVATE "$<$<NOT:$<CONFIG:Debug>>:-O3>")
  target_compile_definitions(${TARGET} PRIVATE "$<$<NOT:$<CONFIG:Debug>>:NDEBUG>")
endfunction()

# Regras de build da biblioteca e ferramentas Flutter.
set(FLUTTER_MANAGED_DIR "${CMAKE_CURRENT_SOURCE_DIR}/flutter")
add_subdirectory(${FLUTTER_MANAGED_DIR})

# Dependências no nível do sistema.
find_package(PkgConfig REQUIRED)
pkg_check_modules(GTK REQUIRED IMPORTED_TARGET gtk+-3.0)

# Build do aplicativo; veja runner/CMakeLists.txt.
add_subdirectory("runner")

# Executa as partes do build feitas pela ferramenta Flutter. Não remova.
add_dependencies(${BINARY_NAME} flutter_assemble)

# Apenas a cópia do executável no bundle gerado pelo install inicia
# corretamente, pois os recursos precisam estar nos locais relativos certos.
# Para evitar que alguém execute a cópia sem bundle, coloque-a em um
# subdiretório em vez do local padrão no topo.
set_target_properties(${BINARY_NAME}
  PROPERTIES
  RUNTIME_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/intermediates_do_not_run"
)


# Regras de build dos plugins gerados, que gerenciam a compilação dos plugins
# e sua inclusão no aplicativo.
include(flutter/generated_plugins.cmake)


# === Instalação ===
# Por padrão, "instalar" apenas cria um bundle relocável no diretório de build.
set(BUILD_BUNDLE_DIR "${PROJECT_BINARY_DIR}/bundle")
if(CMAKE_INSTALL_PREFIX_INITIALIZED_TO_DEFAULT)
  set(CMAKE_INSTALL_PREFIX "${BUILD_BUNDLE_DIR}" CACHE PATH "..." FORCE)
endif()

# Inicia com um diretório de bundle limpo a cada execução.
install(CODE "
  file(REMOVE_RECURSE \"${BUILD_BUNDLE_DIR}/\")
  " COMPONENT Runtime)

set(INSTALL_BUNDLE_DATA_DIR "${CMAKE_INSTALL_PREFIX}/data")
set(INSTALL_BUNDLE_LIB_DIR "${CMAKE_INSTALL_PREFIX}/lib")

install(TARGETS ${BINARY_NAME} RUNTIME DESTINATION "${CMAKE_INSTALL_PREFIX}"
  COMPONENT Runtime)

install(FILES "${FLUTTER_ICU_DATA_FILE}" DESTINATION "${INSTALL_BUNDLE_DATA_DIR}"
  COMPONENT Runtime)

install(FILES "${FLUTTER_LIBRARY}" DESTINATION "${INSTALL_BUNDLE_LIB_DIR}"
  COMPONENT Runtime)

foreach(bundled_library ${PLUGIN_BUNDLED_LIBRARIES})
  install(FILES "${bundled_library}"
    DESTINATION "${INSTALL_BUNDLE_LIB_DIR}"
    COMPONENT Runtime)
endforeach(bundled_library)

# Copia os native assets fornecidos pelo build.dart de todos os pacotes.
set(NATIVE_ASSETS_DIR "${PROJECT_BUILD_DIR}native_assets/linux/")
install(DIRECTORY "${NATIVE_ASSETS_DIR}"
   DESTINATION "${INSTALL_BUNDLE_LIB_DIR}"
   COMPONENT Runtime)

# Recopia integralmente o diretório de assets a cada build para evitar arquivos
# obsoletos de uma instalação anterior.
set(FLUTTER_ASSET_DIR_NAME "flutter_assets")
install(CODE "
  file(REMOVE_RECURSE \"${INSTALL_BUNDLE_DATA_DIR}/${FLUTTER_ASSET_DIR_NAME}\")
  " COMPONENT Runtime)
install(DIRECTORY "${PROJECT_BUILD_DIR}/${FLUTTER_ASSET_DIR_NAME}"
  DESTINATION "${INSTALL_BUNDLE_DATA_DIR}" COMPONENT Runtime)

# Instala a biblioteca AOT apenas em builds que não sejam Debug.
if(NOT CMAKE_BUILD_TYPE MATCHES "Debug")
  install(FILES "${AOT_LIBRARY}" DESTINATION "${INSTALL_BUNDLE_LIB_DIR}"
    COMPONENT Runtime)
endif()
