package com.truthfiles.dto;

import com.truthfiles.entity.DataAnswerType;
import java.util.List;

/**
 * 查證任務（玩家看得到的部分）。不含計算條件與標準答案；
 * solvedAnswer 只在玩家答對後才有值（答對當下即時算出的數字）。
 * choices 只在 CATEGORY 題提供：該維度的全部選項（不透露哪一個是答案）。
 */
public record DataCheckDto(Long checkId, int order, String title, String question, DataAnswerType answerType,
                           boolean completed, int attempts, String solvedAnswer, List<String> choices) {}
