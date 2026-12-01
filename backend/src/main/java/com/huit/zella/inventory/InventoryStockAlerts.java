package com.huit.zella.inventory;

public record InventoryStockAlerts(
        Long lowStock,
        Long outOfStock
) {}
