import os
import shutil
import sys


def get_unique_path(target_path):
    """
    生成唯一的文件路径，避免文件名冲突
    """
    if not os.path.exists(target_path):
        return target_path
    
    # 如果文件已存在，添加数字后缀
    directory, filename = os.path.split(target_path)
    name, ext = os.path.splitext(filename)
    counter = 1
    
    while True:
        new_filename = f"{name}_{counter}{ext}"
        new_path = os.path.join(directory, new_filename)
        if not os.path.exists(new_path):
            return new_path
        counter += 1


def sort_files_by_extension(folder_path, recursive=True):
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
    files_renamed = 0
    empty_folders_to_remove = []

    # 收集所有文件路径（递归或非递归）
    all_files = []
    subfolders = []
    
    for root, dirs, files in os.walk(folder_path):
        # 记录子文件夹路径（用于后续清理空文件夹）
        for d in dirs:
            subfolder_path = os.path.join(root, d)
            # 排除目标分类文件夹（如 pdf/, png/ 等）
            if os.path.basename(subfolder_path) not in folders_created:
                subfolders.append(subfolder_path)
        
        for file in files:
            file_path = os.path.join(root, file)
            # 只处理文件，且排除脚本自身文件
            if os.path.isfile(file_path):
                # 如果是递归模式，处理所有文件；否则只处理根目录文件
                if recursive or root == folder_path:
                    all_files.append(file_path)
        
        # 如果不需要递归，只遍历第一层后就退出
        if not recursive:
            break

    # 处理所有收集到的文件
    for file_path in all_files:
        filename = os.path.basename(file_path)
        
        # 获取文件后缀名（不带点）
        _, ext = os.path.splitext(filename)
        ext = ext.lower().lstrip('.')

        # 如果没有后缀名，放入"other"文件夹
        if not ext:
            ext = "other"

        # 创建目标文件夹（在根目录下）
        target_folder = os.path.join(folder_path, ext)
        if not os.path.exists(target_folder):
            os.makedirs(target_folder)
            folders_created.add(ext)
            print(f"创建文件夹: {ext}")

        # 移动文件到目标文件夹
        target_path = os.path.join(target_folder, filename)
        
        # 检查目标路径是否已存在，避免冲突
        original_target_path = target_path
        target_path = get_unique_path(target_path)
        
        try:
            shutil.move(file_path, target_path)
            files_moved += 1
            if target_path != original_target_path:
                files_renamed += 1
                print(f"移动文件: {filename} -> {ext}/{os.path.basename(target_path)} (重命名以避免冲突)")
            else:
                print(f"移动文件: {filename} -> {ext}/")
        except Exception as e:
            print(f"移动文件失败 {filename}: {e}")

    # 清理空文件夹（仅在递归模式下）
    if recursive:
        # 从最深层开始清理
        for subfolder in sorted(subfolders, key=len, reverse=True):
            if os.path.exists(subfolder) and len(os.listdir(subfolder)) == 0:
                try:
                    os.rmdir(subfolder)
                    empty_folders_to_remove.append(subfolder)
                    print(f"删除空文件夹: {os.path.relpath(subfolder, folder_path)}")
                except Exception as e:
                    print(f"删除空文件夹失败 {subfolder}: {e}")

    print("-" * 50)
    print(f"处理完成!")
    print(f"移动的文件数量: {files_moved}")
    if files_renamed > 0:
        print(f"重命名的文件数量: {files_renamed} (避免文件名冲突)")
    if empty_folders_to_remove:
        print(f"删除的空文件夹: {len(empty_folders_to_remove)} 个")
    print(f"创建的新文件夹: {', '.join(folders_created) if folders_created else '无'}")


def main():
    """
    主函数
    """
    folder_path = None
    recursive = True
    
    # 解析命令行参数
    if len(sys.argv) > 1:
        # 检查是否有 --no-recursive 参数
        if "--no-recursive" in sys.argv:
            recursive = False
            # 移除该参数，以便获取文件夹路径
            sys.argv.remove("--no-recursive")
        
        # 获取文件夹路径
        if len(sys.argv) > 1:
            folder_path = sys.argv[1]
    
    if folder_path is None:
        # 否则提示用户输入文件夹路径
        print("=" * 60)
        print("文件夹管理工具 - 自动按后缀名分类文件")
        print("=" * 60)
        print("功能说明:")
        print("  - 默认递归处理所有子文件夹")
        print("  - 所有文件将整理到根目录下的对应后缀文件夹")
        print("  - 自动处理文件名冲突")
        print("  - 自动删除空的子文件夹")
        print("-" * 60)
        folder_path = input("请输入要整理的文件夹路径: ").strip()

        # 移除路径两端的引号（如果用户输入时加了引号）
        folder_path = folder_path.strip('"').strip("'")
        
        # 询问用户是否递归处理
        recursive_input = input("是否递归处理子文件夹? (Y/n): ").strip().lower()
        if recursive_input == 'n' or recursive_input == 'no':
            recursive = False

    sort_files_by_extension(folder_path, recursive)

    # 等待用户按任意键退出（在Windows上）
    if len(sys.argv) <= 1 or folder_path is None:
        input("\n按回车键退出...")


if __name__ == "__main__":
    main()
