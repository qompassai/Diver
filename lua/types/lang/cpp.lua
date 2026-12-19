#!/usr/bin/env lua
-- /qompassai/Diver/lua/types/lang/cpp.lua
-- Qompass AI Diver CPP Types Config
---@module 'types.lang.cpp'

-- ----------------------------------------
---@version 5.1, JIT
---@meta
---@alias CppStandard                                      'c++11'|'c++14'|'c++17'|'c++20'|'c++23'
---@class CppConfig
---@field compiler                                         'g++'|'clang++'
---@field flags                                            string[]
---@field standard                                         CppStandard
---@class CppModule
---@field compile                                          fun(opts?: table): nil
---@field debug                                            fun(): nil
---@field run                                              fun(): nil
