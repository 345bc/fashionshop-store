package com.huit.zella.productimage;

import lombok.AccessLevel;
import lombok.experimental.FieldDefaults;
import com.huit.zella.common.exception.BusinessException;
import org.junit.jupiter.api.Test;
import org.springframework.mock.web.MockMultipartFile;
import software.amazon.awssdk.core.sync.RequestBody;
import software.amazon.awssdk.services.s3.S3Client;
import software.amazon.awssdk.services.s3.model.PutObjectRequest;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

@FieldDefaults(level = AccessLevel.PRIVATE, makeFinal = true)
class ProductImageFileStorageTest {
    S3Client s3Client = mock(S3Client.class);
    ProductImageFileStorage storage =
            new ProductImageFileStorage(s3Client, "photos", 1024, "https://images.example.com/");

    @Test
    void storesImageInR2AndReturnsPublicUrl() {
        byte[] png = {(byte) 0x89, 'P', 'N', 'G', 13, 10, 0x1a, 10, 0, 0, 0, 0};
        var stored = storage.store(new MockMultipartFile("file", "photo.png", "image/png", png));

        assertEquals("https://images.example.com/product-images/" + stored.fileName(), stored.url());
        verify(s3Client).putObject(argThat((PutObjectRequest request) ->
                request.bucket().equals("photos")
                        && request.key().equals("product-images/" + stored.fileName())
                        && request.contentType().equals("image/png")), any(RequestBody.class));
    }

    @Test
    void storesVariantImageInItsOwnFolder() {
        byte[] png = {(byte) 0x89, 'P', 'N', 'G', 13, 10, 0x1a, 10, 0, 0, 0, 0};
        var stored = storage.storeVariant(new MockMultipartFile("file", "variant.png", "image/png", png));

        assertEquals("https://images.example.com/variant-images/" + stored.fileName(), stored.url());
        verify(s3Client).putObject(argThat((PutObjectRequest request) ->
                request.bucket().equals("photos")
                        && request.key().equals("variant-images/" + stored.fileName())
                        && request.contentType().equals("image/png")), any(RequestBody.class));
    }

    @Test
    void storesSizeGuideImageInItsOwnFolder() {
        byte[] png = {(byte) 0x89, 'P', 'N', 'G', 13, 10, 0x1a, 10, 0, 0, 0, 0};
        var stored = storage.storeSizeGuide(new MockMultipartFile("file", "guide.png", "image/png", png));

        assertEquals("https://images.example.com/size-guide-images/" + stored.fileName(), stored.url());
        verify(s3Client).putObject(argThat((PutObjectRequest request) ->
                request.bucket().equals("photos")
                        && request.key().equals("size-guide-images/" + stored.fileName())
                        && request.contentType().equals("image/png")), any(RequestBody.class));
    }

    @Test
    void rejectsInvalidImageBeforeUpload() {
        assertThrows(BusinessException.class,
                () -> storage.store(new MockMultipartFile("file", "photo.png", "image/png", "not an image".getBytes())));
        verifyNoInteractions(s3Client);
    }

    @Test
    void storesPostCoverInCloudWithDetectedMimeType() {
        byte[] png = {(byte) 0x89, 'P', 'N', 'G', 13, 10, 0x1a, 10, 0, 0, 0, 0};
        var stored = storage.storePost(new MockMultipartFile("file", "cover.exe", "text/plain", png));
        assertEquals("https://images.example.com/post-images/" + stored.fileName(), stored.url());
        verify(s3Client).putObject(argThat((PutObjectRequest request) ->
                request.key().equals("post-images/" + stored.fileName())
                        && request.contentType().equals("image/png")), any(RequestBody.class));
    }

    @Test
    void rejectsEmptyOversizedAndNonImagePostCoversBeforeCloudWrite() {
        assertThrows(BusinessException.class, () -> storage.storePost(new MockMultipartFile("file", new byte[0])));
        assertThrows(BusinessException.class, () -> storage.storePost(new MockMultipartFile("file", new byte[1025])));
        assertThrows(BusinessException.class, () -> storage.storePost(new MockMultipartFile("file", "fake.png", "image/png", "not an image".getBytes())));
        verifyNoInteractions(s3Client);
    }
}
