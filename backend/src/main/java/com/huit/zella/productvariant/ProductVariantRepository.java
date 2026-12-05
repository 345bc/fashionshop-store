package com.huit.zella.productvariant;

import com.huit.zella.inventory.InventoryStockAlerts;
import com.huit.zella.variantimage.VariantImage;
import jakarta.persistence.LockModeType;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;
import java.util.Optional;

public interface ProductVariantRepository extends JpaRepository<ProductVariant, Long> {
    @Query("select distinct item.variant.id from OrderItem item where item.variant.id in :ids")
    List<Long> findVariantIdsWithOrders(@Param("ids") List<Long> ids);

    @Modifying
    @Query(value = """
            DELETE FROM product_variants WHERE id = :id
              AND NOT EXISTS (SELECT 1 FROM order_items WHERE variant_id = :id)
            """, nativeQuery = true)
    int deleteWithoutOrders(@Param("id") Long id);

    @Query("select v from ProductVariant v join fetch v.product p join fetch p.category join fetch v.size join fetch v.color where v.id in :ids")
    List<ProductVariant> findCartVariants(@Param("ids") List<Long> ids);

    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select variant from ProductVariant variant where variant.id = :id")
    Optional<ProductVariant> findByIdForInventoryUpdate(@Param("id") Long id);

    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select variant from ProductVariant variant where variant.id = :id")
    Optional<ProductVariant> findByIdForImageUpdate(@Param("id") Long id);

    boolean existsBySizeId(Integer sizeId);

    boolean existsByColorId(Integer colorId);

    boolean existsBySkuIgnoreCase(String sku);

    boolean existsBySkuIgnoreCaseAndIdNot(String sku, Long id);

    boolean existsByProductIdAndSizeIdAndColorId(Long productId, Integer sizeId, Integer colorId);

    boolean existsByProductIdAndSizeIdAndColorIdAndIdNot(Long productId, Integer sizeId, Integer colorId, Long id);

    Page<ProductVariant> findBySkuContainingIgnoreCase(String sku, Pageable pageable);

    Page<ProductVariant> findByProductId(Long productId, Pageable pageable);

    Page<ProductVariant> findByProductIdAndSkuContainingIgnoreCase(Long productId, String sku, Pageable pageable);

    @Query("""
            select v from ProductVariant v join v.product p join p.category c join v.size sz join v.color cl
            left join p.supplier s
            where (:supplierId is null or s.id = :supplierId)
              and (:status is null or (:status = 'out' and v.stockQuantity - v.reservedQuantity <= 0)
                  or (:status = 'available' and v.stockQuantity - v.reservedQuantity > 0)
                  or (:status = 'low' and v.stockQuantity - v.reservedQuantity between 1 and :lowStockThreshold))
              and (:query = '' or lower(v.sku) like lower(concat('%', :query, '%'))
                  or lower(p.name) like lower(concat('%', :query, '%'))
                  or lower(c.name) like lower(concat('%', :query, '%'))
                  or lower(sz.name) like lower(concat('%', :query, '%'))
                  or lower(cl.name) like lower(concat('%', :query, '%')))
            """)
    Page<ProductVariant> searchInventory(@Param("query") String query, @Param("supplierId") Long supplierId,
                                         @Param("status") String status, @Param("lowStockThreshold") int lowStockThreshold, Pageable pageable);

    @Query("""
            select new com.huit.zella.inventory.InventoryStockAlerts(
                coalesce(sum(case when v.stockQuantity - v.reservedQuantity between 1 and :lowStockThreshold
                    then 1 else 0 end), 0L),
                coalesce(sum(case when v.stockQuantity - v.reservedQuantity <= 0
                    then 1 else 0 end), 0L))
            from ProductVariant v
            """)
    InventoryStockAlerts countInventoryStockAlerts(@Param("lowStockThreshold") int lowStockThreshold);

    @Query("""
            select v from ProductVariant v
            join fetch v.color
            where v.product.id in :productIds
              and v.isActive = true
            order by v.color.id, v.id
            """)
    List<ProductVariant> findCardVariants(
            @Param("productIds") List<Long> productIds
    );

    @Query("""
            select v from ProductVariant v
            join fetch v.color
            join fetch v.size
            where v.product.id = :productId
              and v.isActive = true
            order by v.color.id, v.size.id
            """)
    List<ProductVariant> findDetailVariants(@Param("productId") Long productId);
}
