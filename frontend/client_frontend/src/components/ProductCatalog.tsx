"use client";

import { useState, useEffect, useCallback } from "react";
import { useRouter } from "next/navigation";
import { apiRequest, ApiClientError } from "@/api/apiClient";
import ProductCard from "./ProductCard";
import ProductCardSkeleton from "./skeleton-ui/ProductCardSkeleton";
import FilterSidebar, { type FilterState } from "./FilterSidebar";
import { getProductCards } from "../service/productService";
import type { ApiResponse, PageResponse } from "../type/api";
import type { ProductCardData } from "../type/product";

type ProductCardsResponse =
  ApiResponse<PageResponse<ProductCardData>>;

type CategoryOption = { id: number; name: string; parentId: number | null; parentName: string | null; isActive: boolean };

const defaultFilters: FilterState = { types: [], price: "all" };

const formatPrice = (price: number) => `${Math.round(price).toLocaleString("vi-VN")} VND`;

const sortOptions = [
  { value: "featured", label: "Mới nhất" },
  { value: "low", label: "Giá thấp đến cao" },
  { value: "high", label: "Giá cao đến thấp" },
];

export default function ProductCatalog({
  initialQuery = "",
  initialCategory = "",
  initialCategoryName = "",
  initialCampaignId = null,
  initialNewProducts = false,
}: {
  initialQuery?: string;
  initialCategory?: string;
  initialCategoryName?: string;
  initialCampaignId?: number | null;
  initialNewProducts?: boolean;
}) {
  const router = useRouter();
  // 1. Trạng thái khởi tạo / Truy vấn
  const query = initialQuery.trim();
  const categoryId = /^[1-9]\d*$/.test(initialCategory) ? Number(initialCategory) : null;
  const newProducts = initialNewProducts;
  const campaignId = initialCampaignId;

  // 2. Trạng thái dữ liệu
  const [products, setProducts] = useState<ProductCardData[]>([]);
  const [totalProducts, setTotalProducts] = useState(0);

  // 3. Trạng thái phân trang
  const [page, setPage] = useState(0);
  const currentPage = page + 1;
  const [totalPages, setTotalPages] = useState(0);

  // 4. Trạng thái bộ lọc & sắp xếp
  const [filterOpen, setFilterOpen] = useState(false);
  const closeFilter = useCallback(() => setFilterOpen(false), []);
  const [sortOpen, setSortOpen] = useState(false);
  const [sort, setSort] = useState("featured");
  const [filters, setFilters] = useState<FilterState>({
    ...defaultFilters,
    types: initialCategory ? [initialCategory] : [],
  });
  const [campaignName, setCampaignName] = useState<string>();

  useEffect(() => {
    if (campaignId === null) return;
    const controller = new AbortController();
    async function loadCampaignName() {
      try {
        const response: ApiResponse<{ id: number; name: string }[]> = await apiRequest("/product/campaign-displays/filters", {
          signal: controller.signal,
          cache: "no-store",
          localErrorHandling: true,
        });
        if (!controller.signal.aborted && Array.isArray(response.data)) {
          setCampaignName(response.data.find(campaign => campaign.id === campaignId)?.name);
        }
      } catch {
        // Keep the default campaign heading if its name is unavailable.
      }
    }
    void loadCampaignName();
    return () => controller.abort();
  }, [campaignId]);

  const [categoryOptions, setCategoryOptions] = useState<CategoryOption[]>([]);
  const [categoryParentName, setCategoryParentName] = useState("");
  const [categoriesLoading, setCategoriesLoading] = useState(true);
  const [categoriesError, setCategoriesError] = useState("");
  const [categoryRetry, setCategoryRetry] = useState(0);
  useEffect(() => {
    const controller = new AbortController();
    async function loadCategories() {
      setCategoriesLoading(true);
      setCategoriesError("");
      setCategoryParentName("");
      try {
        if (categoryId == null) {
          setCategoryOptions([]);
          return;
        }
        const detail = await apiRequest(`/category/${categoryId}`, { signal: controller.signal });
        const category = detail.data as CategoryOption;
        if (!category.isActive) { router.replace("/"); return; }
        const parentId = category.parentId ?? category.id;
        const response = await apiRequest(`/category/parents/${parentId}`, { signal: controller.signal });
        if (!Array.isArray(response.data)) throw new Error("Danh mục trả về không hợp lệ.");
        if (!controller.signal.aborted) {
          setCategoryParentName(category.parentName ?? category.name);
          setCategoryOptions((response.data as CategoryOption[]).filter(c => c.isActive && c.parentId === parentId));
          if (category.parentId == null) setFilters(previous => ({ ...previous, types: [] }));
        }
      } catch (error) {
        if (!controller.signal.aborted && error instanceof ApiClientError && error.status === 404) { router.replace("/"); return; }
        if (!controller.signal.aborted) setCategoriesError("Không tải được loại sản phẩm.");
      } finally {
        if (!controller.signal.aborted) setCategoriesLoading(false);
      }
    }
    void loadCategories();
    return () => controller.abort();
  }, [categoryId, categoryRetry, router]);

  const [selectedColorIds, setSelectedColorIds] = useState<number[]>([]);
  const [selectedSizeIds, setSelectedSizeIds] = useState<number[]>([]);

  const selectedFilterCount =
    selectedColorIds.length +
    selectedSizeIds.length +
    Math.max(filters.types.length, Number(categoryId !== null)) +
    Number(Boolean(query)) +
    Number(campaignId !== null) +
    Number(newProducts) +
    (filters.price !== "all" ? 1 : 0);
  const canReset = filters.types.length > 0 || filters.price !== "all" ||
    selectedColorIds.length > 0 || selectedSizeIds.length > 0;

  // 5. Trạng thái tải & lỗi
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState("");
  const [connectionLost, setConnectionLost] = useState(false);
  const [productRetry, setProductRetry] = useState(0);
  const productsLoading = loading || connectionLost;

  //Lọc giá
  let minPrice: number | null = null;
  let maxPrice: number | null = null;

  if (filters.price === "under199") {
    maxPrice = 198999;
  } else if (filters.price === "199to299") {
    minPrice = 199000;
    maxPrice = 299000;
  } else if (filters.price === "299to399") {
    minPrice = 299000;
    maxPrice = 399000;
  } else if (filters.price === "399to499") {
    minPrice = 399000;
    maxPrice = 499000;
  } else if (filters.price === "499to799") {
    minPrice = 499000;
    maxPrice = 799000;
  } else if (filters.price === "799to999") {
    minPrice = 799000;
    maxPrice = 999000;
  } else if (filters.price === "over999") {
    minPrice = 999000;
  }


  useEffect(() => {
    const controller = new AbortController();
    let retryTimer: ReturnType<typeof setTimeout> | undefined;

    async function loadProducts() {
      setLoading(true);
      setError("");

      if (categoriesLoading) return;
      if (!categoriesError && categoryId != null && categoryOptions.length === 0 && filters.types.length === 0) {
        setProducts([]); setTotalProducts(0); setTotalPages(0); setLoading(false); setConnectionLost(false);
        return;
      }
      try {
        const response: ProductCardsResponse = await getProductCards({
            q: query,
            categoryId: categoriesLoading || categoriesError ? categoryId : null,
            categoryIds: filters.types.length ? filters.types.map(Number) : categoryId != null ? categoryOptions.map(c => c.id) : [],
            page,
            size: 12,
            sort,
            colorIds: selectedColorIds,
            sizeIds: selectedSizeIds,
            minPrice,
            maxPrice,
            campaignId,
            newProducts,
            signal: controller.signal,
          });

        if (controller.signal.aborted) return;

        setConnectionLost(false);
        setTotalProducts(response.data.totalElements);

        setProducts(response.data.content);
        setTotalPages(response.data.totalPages);
      } catch (err) {
        if (controller.signal.aborted) return;

        if (err instanceof TypeError) {
          setConnectionLost(true);
          retryTimer = setTimeout(() => setProductRetry((value) => value + 1), 5000);
        } else {
          setConnectionLost(false);
          setError(err instanceof Error ? err.message : "Không tải được sản phẩm");
        }
      } finally {
        if (!controller.signal.aborted) {
          setLoading(false);
        }
      }
    }

    loadProducts();

    return () => {
      controller.abort();
      clearTimeout(retryTimer);
    };
  }, [query, categoryId, page, sort, selectedColorIds, selectedSizeIds, minPrice, maxPrice, campaignId, newProducts, productRetry, filters.types, categoryOptions, categoriesLoading, categoriesError]);

  function applyFilters(next: FilterState, colors = selectedColorIds, sizes = selectedSizeIds) {
    setFilters(next);
    setSelectedColorIds(colors);
    setSelectedSizeIds(sizes);
    setPage(0);
  }

  function toggleColor(colorId: number) {
    applyFilters(filters, selectedColorIds.includes(colorId)
      ? selectedColorIds.filter(id => id !== colorId)
      : [...selectedColorIds, colorId]);
  }

  function toggleSize(sizeId: number) {
    applyFilters(filters, selectedColorIds, selectedSizeIds.includes(sizeId)
      ? selectedSizeIds.filter(id => id !== sizeId)
      : [...selectedSizeIds, sizeId]);
  }

  function clearFilters() {
    applyFilters(defaultFilters, [], []);
  }


  return (
    <>
      <section className="catalog-hero">
        <div>
          <h1>
            {query
              ? `Kết quả tìm kiếm cho “${query}”`
              : categoryId !== null
                ? `Kết quả tìm kiếm cho ${filters.types.length ? filters.types.map(id => categoryOptions.find(c => String(c.id) === id)?.name ?? initialCategoryName).filter(Boolean).join(", ") || "danh mục đã chọn" : categoryParentName || initialCategoryName || "danh mục đã chọn"}`
                : campaignId !== null ? campaignName ?? "Sản phẩm theo chiến dịch" : newProducts ? "Sản phẩm mới" : "Tất cả sản phẩm"}
          </h1>
          <p>Những thiết kế dễ mặc, bảng màu trung tính và phom dáng hiện đại cho tủ đồ mỗi ngày.</p>
        </div>
        <div className="catalog-hero-count">{totalProducts}<span>sản phẩm</span></div>
      </section>

      <div className="mb-6 mt-2 flex flex-col justify-between gap-3 border-b border-black/10 pb-4 sm:flex-row sm:items-center">
        <div className="flex items-center gap-4">
          <button
            className="flex h-9 items-center justify-center gap-2 rounded-full border border-black/20 bg-white px-5 text-[13px] font-semibold tracking-wide text-black transition-all hover:border-black hover:bg-black/5 active:scale-[0.98]"
            onClick={() => setFilterOpen(true)}
            type="button"
            aria-haspopup="dialog"
            aria-controls="catalog-filter"
            aria-expanded={filterOpen}
            aria-label={`Mở bộ lọc, ${selectedFilterCount} lựa chọn đang được chọn`}
          >
            <span className="material-symbols-outlined" style={{ fontSize: 16, strokeWidth: 2 }}>tune</span>
            BỘ LỌC
            {selectedFilterCount > 0 && (
              <span className="flex size-5 items-center justify-center rounded-full bg-black text-[11px] font-bold text-white">
                {selectedFilterCount}
              </span>
            )}
          </button>

          {canReset && (
            <button
              className="text-[13px] font-medium text-black/40 underline-offset-4 transition-colors hover:text-black hover:underline"
              onClick={clearFilters}
            >
              Xóa bộ lọc
            </button>
          )}
        </div>

        <div className="flex items-center gap-2">
          <span className="text-[13px] font-medium text-black/50">Sắp xếp theo</span>
          <div className="relative">
            <button
              onClick={() => setSortOpen(!sortOpen)}
              className="flex w-36.25 items-center justify-between gap-1 bg-transparent text-[14px] font-bold text-black outline-none transition-colors hover:text-black/70"
            >
              <span className="flex-1 truncate text-left">
                {sortOptions.find((opt) => opt.value === sort)?.label}
              </span>
              <span className={`material-symbols-outlined shrink-0 text-[18px] transition-transform duration-300 ${sortOpen ? "rotate-180" : ""}`}>expand_more</span>
            </button>

            {sortOpen && (
              <>
                <div className="fixed inset-0 z-40" onClick={() => setSortOpen(false)} />
                <div className="absolute right-0 top-full z-50 mt-2 w-48 overflow-hidden rounded-xl bg-white py-2 shadow-2xl ring-1 ring-black/5 animate-in fade-in slide-in-from-top-2">
                  {sortOptions.map((opt) => (
                    <button
                      key={opt.value}
                      onClick={() => {
                        setSort(opt.value);
                        setPage(0);
                        setSortOpen(false);
                      }}
                      className={`flex w-full items-center justify-between px-4 py-2.5 text-left text-[14px] transition-colors hover:bg-black/5 ${sort === opt.value ? "font-bold text-black" : "font-medium text-black/60 hover:text-black"}`}
                    >
                      {opt.label}
                      {sort === opt.value && <span className="material-symbols-outlined text-[16px]">check</span>}
                    </button>
                  ))}
                </div>
              </>
            )}
          </div>
        </div>
      </div>

      {productsLoading && products.length === 0 ? (
        <ProductCardSkeleton />
      ) : error ? (
        <p role="alert">{error}</p>
      ) : products.length > 0 ? (
        <div className="grid" aria-busy={productsLoading}>
          {productsLoading && (
            <div className="col-start-1 row-start-1">
              <ProductCardSkeleton />
            </div>
          )}
          <div className={`col-start-1 row-start-1 ${productsLoading ? "invisible" : ""}`} aria-hidden={productsLoading}>
            <div className="modern-products-grid">
              {products.map((product) => (
                <ProductCard
                  key={product.id}
                  id={String(product.id)}
                  slug={product.slug}
                  name={product.name}
                  price={formatPrice(product.salePrice ?? product.basePrice)}
                  originalPrice={product.salePrice ? formatPrice(product.basePrice) : undefined}
                  discountPercent={product.discountPercent}
                  image={product.imageUrl ?? ""}
                  badge={product.badge || undefined}
                  rating={product.averageRating}
                  reviewsCount={product.reviewsCount}
                  colors={product.colors}
                />
              ))}
            </div>

            {totalPages > 1 && (
              <div className="mt-14 flex items-center justify-center gap-6">
                <button
                  disabled={currentPage === 1}
                  onClick={() => {
                    setPage(prev => prev - 1);
                    window.scrollTo({ top: 0, behavior: 'smooth' });
                  }}
                  className="flex items-center justify-center text-black transition-opacity hover:opacity-60 disabled:opacity-20"
                  aria-label="Trang trước"
                >
                  <span className="material-symbols-outlined" style={{ fontSize: 24, strokeWidth: 1 }}>chevron_left</span>
                </button>

                <div className="flex items-center gap-2">
                  {(function () {
                    let pages: (number | string)[] = [];
                    if (totalPages <= 7) {
                      pages = Array.from({ length: totalPages }, (_, i) => i + 1);
                    } else {
                      if (currentPage <= 4) {
                        pages = [1, 2, 3, 4, 5, '...', totalPages];
                      } else if (currentPage >= totalPages - 3) {
                        pages = [1, '...', totalPages - 4, totalPages - 3, totalPages - 2, totalPages - 1, totalPages];
                      } else {
                        pages = [1, '...', currentPage - 1, currentPage, currentPage + 1, '...', totalPages];
                      }
                    }

                    return pages.map((page, index) => {
                      if (page === '...') {
                        return (
                          <span key={`ellipsis-${index}`} className="flex h-10 w-10 items-center justify-center text-[15px] font-medium text-black">
                            ...
                          </span>
                        );
                      }
                      return (
                        <button
                          key={page}
                          onClick={() => {
                            setPage((page as number) - 1);
                            window.scrollTo({ top: 0, behavior: 'smooth' });
                          }}
                          className={`flex h-10 min-w-10 items-center justify-center rounded-xl px-2 text-[15px] transition-colors ${currentPage === page
                            ? 'bg-[#e6e6e6] font-semibold text-black'
                            : 'font-medium text-black hover:bg-black/5'
                            }`}
                        >
                          {page}
                        </button>
                      );
                    });
                  })()}
                </div>

                <button
                  disabled={currentPage === totalPages}
                  onClick={() => {
                    setPage(prev => prev + 1);
                    window.scrollTo({ top: 0, behavior: 'smooth' });
                  }}
                  className="flex items-center justify-center text-black transition-opacity hover:opacity-60 disabled:opacity-20"
                  aria-label="Trang sau"
                >
                  <span className="material-symbols-outlined" style={{ fontSize: 24, strokeWidth: 1 }}>chevron_right</span>
                </button>
              </div>
            )}
          </div>
        </div>
      ) : (
        <div className="empty-catalog">
          <h2>Chưa có sản phẩm phù hợp</h2>
          <p>Hãy thử bỏ bớt bộ lọc hoặc tìm bằng từ khóa khác.</p>
          <button onClick={() => router.replace("/")}>Về trang chủ</button>
        </div>
      )}

      <FilterSidebar
        isOpen={filterOpen}
        onClose={closeFilter}
        showCategoryTypes={categoryId != null}
        categoryOptions={categoryOptions}
        categoryParentName={categoryParentName}
        categoriesLoading={categoriesLoading}
        categoriesError={categoriesError}
        onRetryCategories={() => setCategoryRetry(n => n + 1)}
        value={filters}
        onChange={applyFilters}
        resultCount={totalProducts}
        resultsLoading={productsLoading}
        selectedColorIds={selectedColorIds}
        selectedSizeIds={selectedSizeIds}
        onToggleColor={toggleColor}
        onToggleSize={toggleSize}
        onReset={canReset ? clearFilters : undefined}
      />
    </>
  );
}

