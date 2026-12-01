import ErrorPage from "@/components/ErrorPage";

export default function NotFound() {
  return (
    <ErrorPage
      status={404}
      title="Không tìm thấy trang"
      description="Đường dẫn có thể đã thay đổi hoặc trang đã bị xóa."
    />
  );
}
