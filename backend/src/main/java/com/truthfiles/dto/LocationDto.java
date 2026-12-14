package com.truthfiles.dto;

/** 可調查地點與該處證據數量（不揭露證據內容）。 */
public record LocationDto(String location, Long evidenceCount) {}
