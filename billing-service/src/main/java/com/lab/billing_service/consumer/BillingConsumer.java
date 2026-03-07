package com.lab.billing_service.consumer;

import org.springframework.kafka.annotation.KafkaListener;
import org.springframework.stereotype.Service;

@Service
public class BillingConsumer {

    @KafkaListener(topics = "order-topic")
    public void consume(String message) {

        System.out.println("Invoice generated for order: " + message);

    }
}