macro(sysarchPlayground_configure_linker project_name)
  set(sysarchPlayground_USER_LINKER_OPTION
    "DEFAULT"
      CACHE STRING "Linker to be used")
    set(sysarchPlayground_USER_LINKER_OPTION_VALUES "DEFAULT" "SYSTEM" "LLD" "GOLD" "BFD" "MOLD" "SOLD" "APPLE_CLASSIC" "MSVC")
  set_property(CACHE sysarchPlayground_USER_LINKER_OPTION PROPERTY STRINGS ${sysarchPlayground_USER_LINKER_OPTION_VALUES})
  list(
    FIND
    sysarchPlayground_USER_LINKER_OPTION_VALUES
    ${sysarchPlayground_USER_LINKER_OPTION}
    sysarchPlayground_USER_LINKER_OPTION_INDEX)

  if(${sysarchPlayground_USER_LINKER_OPTION_INDEX} EQUAL -1)
    message(
      STATUS
        "Using custom linker: '${sysarchPlayground_USER_LINKER_OPTION}', explicitly supported entries are ${sysarchPlayground_USER_LINKER_OPTION_VALUES}")
  endif()

  set_target_properties(${project_name} PROPERTIES LINKER_TYPE "${sysarchPlayground_USER_LINKER_OPTION}")
endmacro()
