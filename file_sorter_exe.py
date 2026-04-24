import os
import sys
import shutil
import time
from datetime import datetime


def get_app_dir():
    """
    获取应用程序所在目录
    如果是打包成的exe，使用exe所在目录
    如果是Python脚本，使用脚本所在目录
    """
    if getattr(sys, 'frozen', False):
        return os.path.dirname(sys.executable)
    else:
        return os.path.dirname(os.path.abspath(__file__))


def get_self_paths():
    """
    获取当前程序的完整路径和文件名（用于排除自身）
    返回: (完整路径集合, 文件名集合)
    """
    full_paths = set()
    file_names = set()
    
    if getattr(sys, 'frozen', False):
        exe_path = os.path.abspath(sys.executable)
        full_paths.add(exe_path.lower())
        file_names.add(os.path.basename(exe_path).lower())
    else:
        script_path = os.path.abspath(__file__)
        full_paths.add(script_path.lower())
        file_names.add(os.path.basename(script_path).lower())
    
    return full_paths, file_names


def sort_files_by_extension(folder_path):
    """
    将文件夹中的文件根据后缀名自动分类到对应的子文件夹中
    """
    if not os.path.isdir(folder_path):
        print(f"错误: 路径 '{folder_path}' 不是有效的文件夹")
        return False

    print("=" * 60)
    print("           文件夹整理工具 v2.0")
    print("=" * 60)
    print(f"\n目标文件夹: {folder_path}")
    print("-" * 60)

    files_moved = 0
    files_skipped = 0
    folders_created = set()
    files_renamed = 0

    self_full_paths, self_file_names = get_self_paths()
    
    excluded_file_names = set()
    excluded_file_names.update(self_file_names)
    excluded_file_names.add('file_sorter.py')
    excluded_file_names.add('file_sorter.ps1')
    excluded_file_names.add('file_sorter_exe.py')
    excluded_file_names.add('整理文件夹.bat')
    excluded_file_names.add('整理文件夹_免安装版.bat')
    excluded_file_names.add('generate_test_files.ps1')
    excluded_file_names.add('打包工具.bat')
    
    print(f"当前程序: {list(self_file_names)[0] if self_file_names else '未知'}")
    print("-" * 60)

    items = os.listdir(folder_path)
    files_to_process = []
    
    for item in items:
        item_path = os.path.join(folder_path, item)
        if os.path.isfile(item_path):
            item_full_path = os.path.abspath(item_path).lower()
            item_name_lower = item.lower()
            
            should_exclude = False
            
            if item_full_path in self_full_paths:
                should_exclude = True
            
            if not should_exclude and item_name_lower in excluded_file_names:
                should_exclude = True
            
            if not should_exclude:
                files_to_process.append((item, item_path))

    total_files = len(files_to_process)
    
    if total_files == 0:
        print("\n当前文件夹中没有需要整理的文件。")
        print("-" * 60)
        print("整理完成!")
        return True

    print(f"找到 {total_files} 个文件需要整理。")
    print("-" * 60)
    print("\n开始整理...\n")

    for index, (item, item_path) in enumerate(files_to_process, 1):
        if not os.path.isfile(item_path):
            continue

        _, ext = os.path.splitext(item)
        ext = ext.lower().lstrip('.')

        if not ext:
            ext = "other"

        target_folder = os.path.join(folder_path, ext)
        if not os.path.exists(target_folder):
            try:
                os.makedirs(target_folder)
                folders_created.add(ext)
                print(f"  [创建] 文件夹: {ext}/")
            except Exception as e:
                print(f"  [错误] 创建文件夹 {ext} 失败: {e}")
                files_skipped += 1
                continue

        target_path = os.path.join(target_folder, item)

        if os.path.exists(target_path):
            try:
                timestamp = datetime.now().strftime("%Y%m%d_%H%M%S_%f")[:-3]
                name_no_ext, original_ext = os.path.splitext(item)
                new_name = f"{name_no_ext}_{timestamp}{original_ext}"
                target_path = os.path.join(target_folder, new_name)
                print(f"  [重命名] {item} -> {new_name}")
                files_renamed += 1
            except Exception as e:
                print(f"  [跳过] {item} (目标文件已存在)")
                files_skipped += 1
                continue

        try:
            shutil.move(item_path, target_path)
            files_moved += 1
            progress = int((index / total_files) * 100)
            print(f"  [{progress:3d}%] 移动: {item} -> {ext}/")
        except Exception as e:
            print(f"  [错误] 移动 {item} 失败: {e}")
            files_skipped += 1

    print("\n" + "-" * 60)
    print("整理完成!")
    print("=" * 60)
    print("\n统计信息:")
    print(f"  总文件数:     {total_files}")
    print(f"  已移动:       {files_moved}")
    if files_renamed > 0:
        print(f"  已重命名:     {files_renamed}")
    if files_skipped > 0:
        print(f"  已跳过:       {files_skipped}")
    if folders_created:
        print(f"  新建文件夹:   {', '.join(sorted(folders_created))}")
    print("\n" + "=" * 60)
    
    return True


def main():
    """
    主函数 - 自动检测所在目录并执行整理
    """
    app_dir = get_app_dir()
    
    sort_files_by_extension(app_dir)
    
    print("\n按任意键退出...")
    try:
        input()
    except:
        time.sleep(3)


if __name__ == "__main__":
    main()
