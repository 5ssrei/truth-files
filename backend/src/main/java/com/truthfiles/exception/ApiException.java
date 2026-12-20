package com.truthfiles.exception;

import org.springframework.http.HttpStatus;

/** 預期內的業務錯誤。message 會直接回傳給 APP，不可包含機密內容。 */
public class ApiException extends RuntimeException {

    private final HttpStatus status;

    public ApiException(HttpStatus status, String message) {
        super(message);
        this.status = status;
    }

    public HttpStatus getStatus() { return status; }

    public static ApiException notFound(String message) { return new ApiException(HttpStatus.NOT_FOUND, message); }

    public static ApiException badRequest(String message) { return new ApiException(HttpStatus.BAD_REQUEST, message); }

    public static ApiException conflict(String message) { return new ApiException(HttpStatus.CONFLICT, message); }

    /** 423：封存案件不能查看內容或遊玩。 */
    public static ApiException locked(String message) { return new ApiException(HttpStatus.LOCKED, message); }

    public static ApiException unauthorized(String message) {
        return new ApiException(HttpStatus.UNAUTHORIZED, message);
    }
}
