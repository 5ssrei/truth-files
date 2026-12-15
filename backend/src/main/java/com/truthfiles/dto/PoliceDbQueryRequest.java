package com.truthfiles.dto;

import com.truthfiles.policedb.Dimension;
import com.truthfiles.policedb.PoliceDbFilter;

/**
 * 警政資料庫查詢。filter 可省略（＝全部資料）；groupBy 可省略（＝不分組）；
 * progressId 有值時把查詢記入該案件的調查紀錄。
 */
public record PoliceDbQueryRequest(PoliceDbFilter filter, Dimension groupBy, Long progressId) {}
