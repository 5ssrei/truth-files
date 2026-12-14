package com.truthfiles;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.boot.context.properties.ConfigurationPropertiesScan;

@SpringBootApplication
@ConfigurationPropertiesScan
public class TruthFilesApplication {
    public static void main(String[] args) {
        SpringApplication.run(TruthFilesApplication.class, args);
    }
}
