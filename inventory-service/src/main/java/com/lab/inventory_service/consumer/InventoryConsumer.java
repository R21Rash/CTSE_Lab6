package com.lab.inventory_service.consumer;

import org.springframework.kafka.annotation.KafkaListener;
import org.springframework.stereotype.Service;

@Service
public class InventoryConsumer {

    @KafkaListener(topics = "order-topic")
    public void consume(String message) {

        System.out.println("Inventory Updated for order: " + message);

    }
}