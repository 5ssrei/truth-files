package com.truthfiles.policedb;

/** 一組統計結果（件數、死亡、受傷）。 */
public record CellCounts(long accidents, long deaths, long injuries) {}
