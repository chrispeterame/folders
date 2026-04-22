import os
import shutil
import sys


def sort_files_by_extension(folder_path):
    """
    将文件夹中的文件根据后缀名自动分类到对应的子文件夹中
    """
    if not os.path.isdir(folder_path):
        print(f"错误: 路径 '{folder_path}' 不是有效的文件夹")
        return

    print(f"正在处理文件夹: {folder_path}")
    print("-" * 50)

    # 统计信息
    files_moved = 0
    folders_created = set()

    # 遍历文件夹中的所有文件
    for item in os.listdir(folder_path):
        item_path = os.path.join(folder_path, item)

        # 跳过子文件夹，只处理文件
        if os.path.isfile(item_path):
            # 获取文件后缀名（不带点）
            _, ext = os.path.splitext(item)
            ext = ext.lower().lstrip('.')

            # 如果没有后缀名，跳过或放入"other"文件夹
            if not ext:
                ext = "other"

            # 创建目标文件夹
            target_folder = os.path.join(folder_path, ext)
            if not os.path.exists(target_folder):
                os.makedirs(target_folder)
                folders_created.add(ext)
                print(f"创建文件夹: {ext}")

            # 移动文件到目标文件夹
            target_path = os.path.join(target_folder, item)
            try:
                shutil.move(item_path, target_path)
                files_moved += 1
                print(f"移动文件: {item} -> {ext}/")
            except Exception as e:
                print(f"移动文件失败 {item}: {e}")

    print("-" * 50)
    print(f"处理完成!")
    print(f"移动的文件数量: {files_moved}")
    print(f"创建的新文件夹: {', '.join(folders_created) if folders_created else '无'}")


def main():
    """
    主函数
    """
    if len(sys.argv) > 1:
        # 如果提供了命令行参数，使用参数作为文件夹路径
        folder_path = sys.argv[1]
    else:
        # 否则提示用户输入文件夹路径
        print("=" * 60)
        print("文件夹管理工具 - 自动按后缀名分类文件")
        print("=" * 60)
        folder_path = input("请输入要整理的文件夹路径: ").strip()

        # 移除路径两端的引号（如果用户输入时加了引号）
        folder_path = folder_path.strip('"').strip("'")

    sort_files_by_extension(folder_path)

    # 等待用户按任意键退出（在Windows上）
    if len(sys.argv) <= 1:
        input("\n按回车键退出...")


if __name__ == "__main__":
    main()
