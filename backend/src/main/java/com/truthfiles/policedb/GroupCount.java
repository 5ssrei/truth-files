package com.truthfiles.policedb;

/** 分組統計的一列（未做小數字遮蔽，只在後端使用）。 */
public record GroupCount(String label, long accidents, long deaths, long injuries) {}
